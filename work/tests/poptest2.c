#include <stdio.h>
__declspec(dllimport) int dummy_export(void);
int main(void) { printf("dummy=%d\n", dummy_export()); return 0; }
