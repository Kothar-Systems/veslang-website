#include <inttypes.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef uint64_t qemu_plugin_id_t;
struct qemu_plugin_tb;
struct qemu_plugin_insn;
typedef struct qemu_info_t qemu_info_t;
enum { CB_NO_REGS = 0 };

extern void qemu_plugin_register_vcpu_tb_trans_cb(
    qemu_plugin_id_t,
    void (*)(qemu_plugin_id_t, struct qemu_plugin_tb *)
);
extern size_t qemu_plugin_tb_n_insns(const struct qemu_plugin_tb *);
extern struct qemu_plugin_insn *qemu_plugin_tb_get_insn(const struct qemu_plugin_tb *, size_t);
extern void qemu_plugin_register_vcpu_insn_exec_cb(
    struct qemu_plugin_insn *,
    void (*)(unsigned int, void *),
    int,
    void *
);
extern uint64_t qemu_plugin_insn_vaddr(const struct qemu_plugin_insn *);
extern void qemu_plugin_register_atexit_cb(
    qemu_plugin_id_t,
    void (*)(qemu_plugin_id_t, void *),
    void *
);

__attribute__((visibility("default"))) int qemu_plugin_version = 4;

static uint64_t count;
static const char *path;
static int is_done;

static void write_report(void)
{
    char partial_path[4096];
    FILE *file;

    if (is_done) {
        return;
    }

    is_done = 1;

    snprintf(partial_path, sizeof partial_path, "%s.part", path);
    file = fopen(partial_path, "w");
    fprintf(file, "%" PRIu64 "\n", count);
    fclose(file);
    rename(partial_path, path);
}

static uint64_t loop_address;
static uint64_t count_at_loop;

/* A program that stays within 16 bytes for 20,000 instructions has reached its last loop. */
static void count_instruction(unsigned int processor, void *data)
{
    uint64_t address = (uint64_t)(uintptr_t)data;

    if (processor || is_done) {
        return;
    }

    if (address + 16 < loop_address || address > loop_address + 16) {
        loop_address = address;
        count_at_loop = count;
    } else if (count - count_at_loop > 20000) {
        count = count_at_loop;
        write_report();

        return;
    }

    count++;
}

static void watch_block(qemu_plugin_id_t plugin, struct qemu_plugin_tb *block)
{
    size_t instructions = qemu_plugin_tb_n_insns(block);

    for (size_t i = 0; i < instructions; i++) {
        struct qemu_plugin_insn *instruction = qemu_plugin_tb_get_insn(block, i);
        void *address = (void *)(uintptr_t)qemu_plugin_insn_vaddr(instruction);

        qemu_plugin_register_vcpu_insn_exec_cb(
            instruction,
            count_instruction,
            CB_NO_REGS,
            address
        );
    }
}

static void finish_count(qemu_plugin_id_t plugin, void *data)
{
    write_report();
}

__attribute__((visibility("default"))) int qemu_plugin_install(
    qemu_plugin_id_t plugin,
    const qemu_info_t *machine,
    int argc,
    char **argv
)
{
    for (int i = 0; i < argc; i++) {
        if (!strncmp(argv[i], "out=", 4)) {
            path = strdup(argv[i] + 4);
        }
    }

    qemu_plugin_register_vcpu_tb_trans_cb(plugin, watch_block);
    qemu_plugin_register_atexit_cb(plugin, finish_count, NULL);

    return 0;
}
