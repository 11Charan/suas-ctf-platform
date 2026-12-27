#include <stdio.h>
#include <stdint.h>
#include <stddef.h>
#include <unistd.h>

struct MaintenanceReq
{
    char op_name[32];
    uint32_t code;
};

_Static_assert(
    offsetof(struct MaintenanceReq, code) == 32,
    "Unexpected memory layout"
);

void shutdown_service(void)
{

    printf("\nAuthorization successful!\n");
    printf("SMP STATUS: OFFLINE\n");

    execl("/bin/sh", "sh", (char *)NULL);
    perror("Shell execution failed");
}

int main(void)
{
    struct MaintenanceReq req = {0};

    setvbuf(stdout, NULL, _IONBF, 0);

    printf("==================================\n");
    printf(" SMP TECHNOLOGIES - MAINTENANCE   \n");
    printf("==================================\n");

    printf("Enter operator name: ");


    fread(&req, 1, sizeof(req), stdin);

    if (req.code == 0xDEADBEEF)
    {
        shutdown_service();
    }
    else
    {
        printf("\nAuthorization denied.\n");
        printf("Insufficient privileges.\n");
    }

    return 0;
}
