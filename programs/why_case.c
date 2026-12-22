enum command { STOP, RUN, BRAKE };

switch (command) {
case STOP:
    set_duty(0);
    break;
case RUN:
    set_duty(500);
    break;
}
