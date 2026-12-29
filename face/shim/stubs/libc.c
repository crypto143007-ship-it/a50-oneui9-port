void*memcpy(void*a,const void*b,unsigned long n){return a;}
void*memset(void*a,int b,unsigned long n){return a;}
long syscall(long n,...){return 0;}
long write(int f,const void*b,unsigned long n){return 0;}
int close(int f){return 0;}
void*malloc(unsigned long n){return 0;}
void free(void*p){}
unsigned long strlen(const char*s){return 0;}
int __system_property_get(const char*n,char*v){return 0;}
int atoi(const char*s){return 0;}
void*mmap(void*a,unsigned long l,int p,int f,int d,long o){return 0;}
int munmap(void*a,unsigned long l){return 0;}
int clock_gettime(int c,void*t){return 0;}
