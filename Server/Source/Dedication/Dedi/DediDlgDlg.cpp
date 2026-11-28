// DediDlgDlg.cpp : 구현 파일
//

#include "pch.h"

#ifdef BUILDMODE_DLG

#include "DediDlg.h"
#include "DediDlgDlg.h"
#include "GroupMaker.h"
#include "iocpServer.h"
#include "ServerDef.h"

#ifdef _DEBUG
#define new DEBUG_NEW
#endif

// 응용 프로그램 정보에 사용되는 CAboutDlg 대화 상자입니다.

class CAboutDlg : public CDialog
{
public:
	CAboutDlg();

	// 대화 상자 데이터
	enum
	{
		IDD = IDD_ABOUTBOX
	};

protected:
	virtual void DoDataExchange(CDataExchange* pDX); // DDX/DDV 지원

	// 구현
protected:
	DECLARE_MESSAGE_MAP()
};

CAboutDlg::CAboutDlg() : CDialog(CAboutDlg::IDD)
{
}

void CAboutDlg::DoDataExchange(CDataExchange* pDX)
{
	CDialog::DoDataExchange(pDX);
}

BEGIN_MESSAGE_MAP(CAboutDlg, CDialog)
END_MESSAGE_MAP()


// CDediDlgDlg 대화 상자


CDediDlgDlg::CDediDlgDlg(CWnd* pParent /*=NULL*/) : CDialog(CDediDlgDlg::IDD, pParent), m_sServerList(_T(""))
{
	m_hIcon = AfxGetApp()->LoadIcon(IDR_MAINFRAME);
}

void CDediDlgDlg::DoDataExchange(CDataExchange* pDX)
{
	CDialog::DoDataExchange(pDX);
	DDX_Text(pDX, IDC_EDIT1, m_sServerList);
}

BEGIN_MESSAGE_MAP(CDediDlgDlg, CDialog)
ON_WM_SYSCOMMAND()
ON_WM_PAINT()
ON_WM_QUERYDRAGICON()
//}}AFX_MSG_MAP
ON_WM_DESTROY()
ON_WM_TIMER()
END_MESSAGE_MAP()


// CDediDlgDlg 메시지 처리기

BOOL CDediDlgDlg::OnInitDialog()
{
	CDialog::OnInitDialog();

	// 시스템 메뉴에 "정보..." 메뉴 항목을 추가합니다.

	// IDM_ABOUTBOX는 시스템 명령 범위에 있어야 합니다.
	ASSERT((IDM_ABOUTBOX & 0xFFF0) == IDM_ABOUTBOX);
	ASSERT(IDM_ABOUTBOX < 0xF000);

	CMenu* pSysMenu = GetSystemMenu(FALSE);
	if (pSysMenu != NULL)
	{
		CString strAboutMenu;
		strAboutMenu.LoadString(IDS_ABOUTBOX);
		if (!strAboutMenu.IsEmpty())
		{
			pSysMenu->AppendMenu(MF_SEPARATOR);
			pSysMenu->AppendMenu(MF_STRING, IDM_ABOUTBOX, strAboutMenu);
		}
	}

	// 이 대화 상자의 아이콘을 설정합니다. 응용 프로그램의 주 창이 대화 상자가 아닐 경우에는
	// 프레임워크가 이 작업을 자동으로 수행합니다.
	SetIcon(m_hIcon, TRUE);  // 큰 아이콘을 설정합니다.
	SetIcon(m_hIcon, FALSE); // 작은 아이콘을 설정합니다.

	startTime = CTime::GetCurrentTime();
	GetDlgItem(IDC_START_TIME)->SetWindowText(startTime.Format("%Y-%m-%d %H:%M:%S"));

	char szTitle[512] = {
	    '\0',
	};
	i3String::Format(szTitle, sizeof(szTitle), "Dedication Ver:%d.%d.%d.%d (%s %s)", VER_GAME, VER_SC_PROTOCOL,
	                 VER_DATE, g_GetBuildCount(), g_preMacroDateToInt(), __TIME__);
	SetWindowText(szTitle);

	// TODO: 여기에 추가 초기화 작업을 추가합니다.
	{
		char Temp[SERVER_STRING_COUNT];
		GetCurrentDirectory(SERVER_STRING_COUNT, Temp);
		g_SetCurrentPath(Temp);
	}

	INT32 result = g_InitServer();

	if (result == EVENT_ERROR_SUCCESS)
	{
		SetTimer(SERVER_UPDATE_MAIN, 10, NULL);
	}
	else
	{
		switch (result)
		{
		case SERVER_ERROR_NETWORK:
			MessageBox("네트워크를 초기화 못했습니다.", "Error");
			break;
		case SERVER_ERROR_CONFIGINI:
			MessageBox("config.ini를 읽어 들이지 못했습니다.", "Error");
			break;
		case SERVER_ERROR_LOGFILE:
			MessageBox("LogFile을 생성하지 못했습니다.", "Error");
			break;
		case SERVER_ERROR_SYSTEMLOG:
			MessageBox("System Log를 초기화 못했습니다.", "Error");
			break;
		case SERVER_ERROR_CONTROLSERVER:
			MessageBox("ControlServer를 연결하지 못했습니다.", "Error");
			break;
		case SERVER_ERROR_CONTROL:
			MessageBox("Control 정보를 읽어 들이지 못했습니다.", "Error");
			break;
		//case SERVER_ERROR_UDPMODULE:			MessageBox("UdpModule을 초기화 못했습니다.", "Error");																break;
		//case SERVER_ERROR_GROUPMAKER:			MessageBox("GroupMaker를 초기화 못했습니다.", "Error");																break;
		//case SERVER_ERROR_XMLFILELOADING:		MessageBox("XML File Loading Fail.","Error");																		break;
		//case SERVER_ERROR_XMLFILENATIONALCODE:	MessageBox("Config.ini TransMethod value is 0","Error");														break;
		case SERVER_ERROR_PHYSICS:
			MessageBox("PhysX 초기화 실패하였습니다.\nPhysX System Software를 설치하고 재부팅 후 실행해주세요.",
			           "Error");
			break;
		case SERVER_ERROR_NOT_ENOUGH_HACK_NAME:
			MessageBox("HACK_TYPE_의 갯수와 g_pszHackName의 갯수가 일치하지 않습니다.", "Error");
			break;
		default:
			MessageBox("알수 없는 이유로 초기화를 못했습니다.", "Error");
			break;
		}

		g_DestroyServer(result);
		PostQuitMessage(0);
		return FALSE;
	}

	// test code : start 확인용
	//g_StartServer();

	return TRUE; // 컨트롤에 대한 포커스를 설정하지 않을 경우 TRUE를 반환합니다.
}

void CDediDlgDlg::OnSysCommand(UINT nID, LPARAM lParam)
{
	if ((nID & 0xFFF0) == IDM_ABOUTBOX)
	{
		CAboutDlg dlgAbout;
		dlgAbout.DoModal();
	}
	else
	{
		CDialog::OnSysCommand(nID, lParam);
	}
}

// 대화 상자에 최소화 단추를 추가할 경우 아이콘을 그리려면
// 아래 코드가 필요합니다. 문서/뷰 모델을 사용하는 MFC 응용 프로그램의 경우에는
// 프레임워크에서 이 작업을 자동으로 수행합니다.

void CDediDlgDlg::OnPaint()
{
	if (IsIconic())
	{
		CPaintDC dc(this); // 그리기를 위한 디바이스 컨텍스트

		SendMessage(WM_ICONERASEBKGND, reinterpret_cast<WPARAM>(dc.GetSafeHdc()), 0);

		// 클라이언트 사각형에서 아이콘을 가운데에 맞춥니다.
		int cxIcon = GetSystemMetrics(SM_CXICON);
		int cyIcon = GetSystemMetrics(SM_CYICON);
		CRect rect;
		GetClientRect(&rect);
		int x = (rect.Width() - cxIcon + 1) / 2;
		int y = (rect.Height() - cyIcon + 1) / 2;

		// 아이콘을 그립니다.
		dc.DrawIcon(x, y, m_hIcon);
	}
	else
	{
		CDialog::OnPaint();
	}
}

// 사용자가 최소화된 창을 끄는 동안에 커서가 표시되도록 시스템에서
//  이 함수를 호출합니다.
HCURSOR CDediDlgDlg::OnQueryDragIcon()
{
	return static_cast<HCURSOR>(m_hIcon);
}

void CDediDlgDlg::OnDestroy()
{
	CDialog::OnDestroy();

	// TODO: Add your message handler code here
	KillTimer(SERVER_UPDATE_MAIN);

	g_DestroyServer(SERVER_ERROR_NO);
}

void CDediDlgDlg::OnTimer(UINT nIDEvent)
{

	CTime theTime = CTime::GetCurrentTime();
	CTimeSpan elapsed = theTime - startTime;

	GetDlgItem(IDC_START_TIME)->SetWindowText(startTime.Format("%Y-%m-%d %H:%M:%S"));
	GetDlgItem(IDC_RUNNING_TIME)->SetWindowText(elapsed.Format("%Ddays %H:%M:%S"));


#ifdef _DEBUG
//	console_printf("Maximum Lock Time: %d ms\n", g_pStatistics->getMaxTimeToLockRequire());
#endif

	// TODO: Add your message handler code here and/or call default
	g_UpdateServer();
	char pServerList[32];
	if (g_pRoomManager)
	{
		i3String::Format(pServerList, sizeof(pServerList), " %d", g_pRoomManager->m_i32RoomCount);
	}
	m_sServerList = pServerList;

	if (SERVER_STATE_START == g_eServerState)
	{
		GetDlgItem(IDC_STATIC_SERVER_STATE)->SetWindowText("Server Running...");
	}
	else
	{
		GetDlgItem(IDC_STATIC_SERVER_STATE)->SetWindowText("Server Stopping...");
	}

	//Update Dlg
	UpdateData(false);

	CDialog::OnTimer(nIDEvent);
}

#endif