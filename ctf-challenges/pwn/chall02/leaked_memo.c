#include <stdio.h>
#include <stdlib.h>
#include <string.h>

int main() {
    char username[128];
    char secret[128];

    FILE *fp = fopen("flag.txt", "r");

    if (fp == NULL) {
        puts("Internal error.");
        return 1;
    }

    fgets(secret, sizeof(secret), fp);
    fclose(fp);

    puts("==================================");
    puts("    SMP TECHNOLOGIES -  TERMINAL  ");
    puts("==================================");

    printf("Enter your username: ");

    if (fgets(username, sizeof(username), stdin) == NULL) {
        return 1;
    }

    puts("\nValidating the Credentials!!");
    printf("[+]Welcome, ");
    
    printf(username, "SMP_EMPLOYEE", secret);

    puts("\nSession terminated.");

    return 0;
}
