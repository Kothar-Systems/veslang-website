# Write a plugin
> The files, the messages, the rights and the limits.

A plugin is a program that the editor starts. It reads messages from its standard input and writes messages to its standard output, one on each line. Any language that can do this will do.

It runs with the rights of your account. The rights in `plugin.json` limit only what the editor does for it.

## A small plugin

This one adds a command that counts the lines of the file in view. It needs SBCL, a Common Lisp compiler. Make a folder for it:

```sh
mkdir -p ~/.config/editor/plugins/line_count
```

Save three files there. The first is `plugin.json`:

```json
{
  "name": "line_count",
  "version": "1.0",
  "description": "Says how many lines the file in view has.",
  "program": ["sbcl", "--script", "line_count.lisp"],
  "commands": [{ "id": "count", "title": "Count the lines" }],
  "allows": ["read_text"]
}
```

The second is `line_count.lisp`:

```text
;;;; Says how many lines the file in view has.

(load (merge-pathnames "json.lisp" *load-truename*))

(defun send-message (&rest names-and-values)
  (write-line (json:print-to-text (apply #'json:object "jsonrpc" "2.0" names-and-values)))
  (finish-output))

(defun count-lines (text)
  (with-input-from-string (lines text)
    (loop while (read-line lines nil)
          count t)))

(defun show-text (text)
  (send-message "method" "message/show" "params" (json:object "text" text)))

(defun answer-request (message method)
  (send-message "id" (json:find-member message "id") "result" :null)

  (when (string= method "command")
    (send-message "id" "text" "method" "editor/text" "params" (json:object))))

(defun take-answer (message)
  (show-text (if (json:has-member message "error")
                 (json:find-member message "error" "message")
                 (format nil "Lines in this file: ~d"
                         (count-lines (json:find-member message "result" "text"))))))

(loop for line = (read-line *standard-input* nil)
      while line
      do (let* ((message (json:parse line))
                (method (json:find-member message "method")))
           (cond
             ((equal method "stop") (return))
             (method (answer-request message method))
             (t (take-answer message)))))
```

The third is [json.lisp](../web/plugins/line_count/json.lisp), which reads and writes the messages.

Choose "Show plugins" in the command list, "Reload plugins" in the pane, and then "Allow". "Count the lines" is now in the command list, and the number appears in the last row of the window.

## The file plugin.json

| Field | What it holds |
|---|---|
| `name` | Up to 64 letters, digits, dots, hyphens and underscores. Every plugin needs one. |
| `version` | Any text that isn't empty. Every plugin needs one. |
| `program` | The program and its arguments. It starts in the folder of the plugin. Every plugin needs one. |
| `description` | A text for the pane that lists the plugins. |
| `commands` | An `id` and a `title` for each command. The editor reads a `key` too and doesn't use it yet. |
| `files` | Patterns such as `*.ves` or `src/**/*.c`. A file that matches sends `file_opened` when it comes into view. |
| `events` | `saved` is the one event to ask for. |
| `panes` | An `id`, a `title` and a `side` for each pane. The side is `left`, `right` or `bottom`. |
| `allows` | The rights that the plugin asks for. |

The pane that lists the plugins has each mistake in the file with its line.

The program starts when there is work for it: a command, a pane on the screen, a file that matches or an event. The editor never loads a plugin from the project that is open.

## Messages from the editor

The messages follow JSON-RPC 2.0. One with an `id` wants an answer with the same `id`, and `null` is enough:

```json
{"jsonrpc": "2.0", "id": 1, "result": null}
```

| Method | When it comes | What `params` holds |
|---|---|---|
| `start` | First, each time the program starts | `folder`, `theme`, `language` |
| `command` | Somebody runs your command | `id`, and `context` with the `path` of the file in view |
| `event` | A file was opened or saved | `name`, and `details` with the `path` |
| `pane/show` | Your pane is on the screen | `pane` |
| `pane/hide` | Your pane has left the screen | `pane` |
| `pane/action` | Somebody used your pane | `pane`, `node`, `action`, `value` |
| `stop` | The program has to end | Nothing, and it wants no answer |

An `action` is `press`, `change` or `enter`.

A command that failed answers with an error, and the editor shows its message:

```json
{"jsonrpc": "2.0", "id": 3, "error": {"code": 1, "message": "There is nothing to count"}}
```

## Messages to the editor

These need no right. Send them without an `id`, or with one to learn whether they were taken.

| Method | What it does | What `params` holds |
|---|---|---|
| `message/show` | Shows a sentence. | `text` |
| `status/set` | Puts a text under the name of the plugin in the list. | `text` |
| `marks/set` | Puts marks beside lines of a file. | `path`, and `marks` with a `line` and a `text` each |
| `notes/set` | Puts notes beside lines of a file. | `path`, and `notes` with a `line` and a `text` each |
| `pane/set` | Replaces what a pane shows. | `pane`, `tree` |

Lines count from 1. New marks or notes replace the earlier ones of that file.

## Calls that need a right

| Method | Right | What it does |
|---|---|---|
| `editor/text` | `read_text` | Gives the `path` and `text` of the file in view, with the `start` and `end` of the selection in bytes. |
| `editor/replace` | `change_text` | Puts a `text` in place of the selection, as one step to undo. |
| `editor/open` | `open_files` | Shows the file `path` at a `line`. |

Send them with an `id` that you choose, and the answer has the same one. The editor asks once for all the rights of a plugin.

A call works only for files in the folder that is open. `editor/replace` also needs a file that you read or got a command for, with no change since.

An error has one of these codes:

- `-32000` says that the editor refused the call.
- `-32001` says that a right is missing, or that too many calls are open.
- `-32601` says that there is no such call.
- `-32602` says that the content is wrong.

## What a pane shows

A pane shows a tree of nodes, and each node has a `kind`:

```json
{"kind": "column", "children": [
  {"kind": "heading", "text": "Build"},
  {"kind": "bar", "value": 0.4},
  {"kind": "choice", "id": "mode", "options": ["debug", "release"], "value": "debug"},
  {"kind": "button", "id": "run", "text": "Run"}
]}
```

| Kind | Its own fields |
|---|---|
| `column`, `list`, `row` | `children` |
| `text`, `heading`, `code` | `text`. With an `id` it can be pressed. |
| `button` | `text` |
| `field` | `value`, and `text` as the hint in an empty one |
| `check` | `text`, and `value` as `true` or `false` |
| `choice` | `options` and `value` |
| `table` | `columns`, and one `row` in `children` for each line |
| `bar` | `value` from 0 to 1 |
| `line_chart` | `points` with a `text`, or `lines` with a `name` and `points` each |
| `image` | `path`. The editor shows the path as text for now. |
| `spacer`, `separator` | None |

A node without an `id` sends nothing when it is used, and no two nodes of a tree share one. `color` gives a text one of the colors `plain`, `link`, `value`, `quiet`, `error`, `removed`, `added` or `good`.

## Limits

- A plugin and all it starts have 512 MiB of memory.
- It ends after 300 seconds without work, an open request or a pane on the screen.
- A request without an answer counts as a failure after 5 seconds. After 5 failures in a row the editor stops the plugin.
- After `stop` it has 500 milliseconds to end.
- A tree has at most 5,000 nodes and 1 MiB.
- `editor/text` gives files of up to 4 MiB.

## Finding a fault

The pane that lists the plugins says why one stopped or didn't start. After an exit code above 0 it has the last line of the standard error.

You can also start the program by hand and give it a message:

```sh
cd ~/.config/editor/plugins/line_count
echo '{"jsonrpc":"2.0","id":1,"method":"command","params":{"id":"count"}}' \
  | sbcl --script line_count.lisp
```

It answers with two messages:

```out
{"jsonrpc":"2.0","id":1,"result":null}
{"jsonrpc":"2.0","id":"text","method":"editor/text","params":{}}
```

Write only messages to the standard output, and a log to a file. The editor can't read any other line there.
