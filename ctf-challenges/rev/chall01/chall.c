#include <stdio.h>
#include <string.h>

int main(void){
    char pass[64];
    const char *correct = "SMP_53CUr3_4uTH3nT1c4T10n_53Rv1C3";

    printf("=============================\n");
    printf("   SMP TECHNOLOGIES - LOGIN  \n");
    printf("=============================\n");

    printf("Enter the password: ");

    if(fgets(pass,sizeof(pass),stdin) == NULL)
        return 1;
    
    pass[strcspn(pass, "\r\n")] = '\0';

    if (strcmp(pass,correct) == 0){
        printf("\n[+] Access Granted! \n");
        printf("Welcome to SMP Technologies!");
        printf("Flag: SUASCTF{%s}\n",correct);
    }
}