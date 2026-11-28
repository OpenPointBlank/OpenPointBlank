#ifndef GPKIT_H
#define GPKIT_H

#ifndef GPK_API
#define GPK_API __stdcall
#endif


/* ====================================================================
* ISDCltDynCode: client side dynamic code component. ISDCltDynCode provides
* dynamic encrypt and decrypt methods.
*
* Usage: 
* 1. Create ISDCltDynCode component, call SDCreateCltDynCode
* 2. Call ISDCltDynCode.SetDynCode to when getting dynamic code from server
* 3. To encrypt: call ISDCltDynCode::Encode
* 4. To decrypt: call ISDCltDynCode::Decode
* 5. when finish, call ISDCltDynCode::Release to release the component
*/

typedef void(GPK_API* fnGPK_CltCallBack)(void* Object, unsigned char* lpData, unsigned long nLen);

namespace SGPK
{

class IGPKCltDynCode
{
public:
	//Function: set dynamic code
	//Return: true if successful
	//Remark: this will overwrite the dynamic doe set before
	virtual bool GPK_API SetDynCode(const unsigned char* lpDynCode, int nLen) = 0;

	//Function: encrypt the data, it will return false if called without setting dynamic code
	//Parameter: lpData, the original data, it is used as a [in, out] parameter
	//		       nLen, the data length, it will not change after encryption
	//Return: true if successful
	virtual bool GPK_API Encode(unsigned char* lpData, unsigned long nLen) = 0;

	//Function: decrypt the data, it will return false if called without setting dynamic code
	//Parameter: lpData, the original data to be decrypted, it is used as a [in, out] parameter
	//		       nLen, the data length, it will not change after decryption
	//Return: true if successful
	virtual bool GPK_API Decode(unsigned char* lpData, unsigned long nLen) = 0;

	//Function: Release the component
	virtual void GPK_API Release() = 0;


	//GPK2.X
	//Function: 뇹잿譚륩蛟똥랙윱돨Auth鑒앴。
	//Parameter: Object, 痰黨쀼딧돨뚤蹶寧濾，옵콘角寧몸socket，冷옵콘角寧몸痰빵잚된。逞冷옵콘槨NULL,야竟뚤蹶잚謹譚踏狗솥뭐엄땍
	//		     SendToSvr，쀼딧변鑒
	//           lpData:[in,out],鑒앴寧濾，뇹잿빈鱗槨渴놔鑒앴寧濾
	//           nLen:鑒앴낀똑
	//Return: 댕黨0槨셕炬빈鑒앴돨낀똑，뤠橙깊刻셕炬呵겨

	virtual int GPK_API ProcessAuth(void* Object, fnGPK_CltCallBack SendToSvr, unsigned char* lpData,
	                                unsigned long nLen) = 0;
};

/* ====================================================================

	*변鑒綱츠:
	*폘땡GPK

	*꽝鑒綱츠:
	*UpdateServerURL - 뫘劤륩蛟포돨URL뒈囹
	*GameCode - 踏狗덜뵀, 8俚쌘낀, 속\0써棺離낀槨9俚쌘낀

	*럿쀼令:
	*TRUE - 냥묘
	*FALSE - 呵겨
	*/

extern "C" IGPKCltDynCode* GPK_API GPKStart(IN LPCSTR UpdateServerURL, IN LPCSTR GameCode);

//extern "C"  bool GPK_API SetGPKCltCallBack(fnGPK_CltCallBack SendToSvr);
}


#endif
