#include <stdio.h>
#include <stdint.h>

uint32_t get_dept_policy(unsigned int dept){
    switch(dept){
        case 1:
            return 0x12;
        
        case 2:
            return 0x25;
        
        case 3:
            return 0x4A;
        
        case 4:
            return 0x31;
        
        default:
            return 0;

    }
}

int validate_clearance(unsigned int clr){
    if (clr < 1 || clr > 5)
        return 0;
    
    return ((1U << clr) & 0x10U) != 0;
}

int validate_ticket(unsigned int ticket){
    if(ticket < 1000 || ticket > 9999)
        return 0;
    

    unsigned int pref = ticket / 100;
    unsigned int suf = ticket % 100;

    if(pref + suf != 45)
        return 0;
    
    if (pref != suf + 9)
        return 0;
    
    return 1;
}

void restricted_audit_report(unsigned int dept,
                            unsigned int clr,
                            unsigned int ticket)
{
    printf("==============================\n");
    printf("   SMP TECHNOLOGIES - REPORT  \n");
    printf("==============================\n");
    
    printf("Project: Hochschule Schmalkalden\n");
    printf("Status: Active\n");
    printf("Unauthorized Data: CONFIRMED\n");
    printf("Illegal Surveillance: CONFIRMED\n");
    printf("Corruption: CONFIRMED\n");

    printf("\n Flag: SUASCTF{4udit_%u_%u_%04u}\n",
        dept, clr, ticket);
    
}

int main(void)
{
    unsigned int dept;
    unsigned int clr;
    unsigned int ticket;

    printf("====================================\n");
    printf("   SMP TECHNOLOGIES - AUDIT SYSTEM  \n");
    printf("====================================\n");
    
    printf("1. HR Dept\n");
    printf("2. Finance Dept\n");
    printf("3. Compliance Dept\n");
    printf("4. Engineering Dept\n");
    printf("5. Administrator Dept\n");

    printf("\n Select Department: ");
    if(scanf("%u", &dept) != 1)
        return 1;
    
    printf("Enter Security Clearance (1-5): ");
    if(scanf("%u", &clr) != 1)
        return 1;
    
    printf("Enter the Ticket: ");
    if(scanf("%u", &ticket) != 1)
        return 1;
    
    uint32_t policy = get_dept_policy(dept);

    if(policy == 0){
        printf("\n Invalide Department!\n");
        return 1;
    }

    if(!(policy & 0x40U)){
        printf("\n No confidential reports available. \n");
        return 0;
    }

    if(!validate_clearance(clr)){
        printf("\n Insuffcient Security Clearance! \n");
        return 0;
    }
    if(!validate_ticket(ticket)){
        printf("\n Invalid Audit Ticket! \n");
        return 0;
    }

    restricted_audit_report(dept,clr, ticket);
    return 0;

}
