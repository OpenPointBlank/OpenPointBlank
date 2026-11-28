/* Drop-in no-op stub for missing Garena OpenSSL libeay32MD.lib (Win32).
 * Only used by Garena RSA login workers (PH/SM/TH/VN). Replace libeay32MD.lib
 * with the real OpenSSL 1.0.x x86 static library if Garena RSA auth is needed. */
#include <stddef.h>

void* BIO_s_file(void)
{
	return NULL;
}
void* BIO_new(const void* type)
{
	(void)type;
	return NULL;
}
long BIO_ctrl(void* bp, int cmd, long larg, void* parg)
{
	(void)bp;
	(void)cmd;
	(void)larg;
	(void)parg;
	return 0;
}
void BIO_free_all(void* a)
{
	(void)a;
}
void* PEM_read_bio_RSA_PUBKEY(void* bp, void** x, void* cb, void* u)
{
	(void)bp;
	(void)x;
	(void)cb;
	(void)u;
	return NULL;
}
int RSA_size(const void* rsa)
{
	(void)rsa;
	return 0;
}
int RSA_private_encrypt(int flen, const unsigned char* from, unsigned char* to, void* rsa, int padding)
{
	(void)flen;
	(void)from;
	(void)to;
	(void)rsa;
	(void)padding;
	return -1;
}
int RSA_public_decrypt(int flen, const unsigned char* from, unsigned char* to, void* rsa, int padding)
{
	(void)flen;
	(void)from;
	(void)to;
	(void)rsa;
	(void)padding;
	return -1;
}
void RSA_free(void* r)
{
	(void)r;
}
