#include "stdafx.h"
#include "SubTitleFix.h"

const wchar_t* const CSubtitleFix::sm_pszConfigString = L"SubtitleFix";

CSubtitleFix::CSubtitleFix()
:CFixBaseT(L"Widescreen subtitle fix")
{

}

void CSubtitleFix::ReplacementFunc(XWindow& XWinThis, CSubtitleFix& /*Context*/, FFrame& Stack, RESULT_DECL)
{
    P_GET_OBJECT(UClass, pNewClass);
    P_GET_UBOOL_OPTX(bShow, 1);
    P_FINISH;

    //Note: we don't replace CinematicWindow, which has the same quirk. Advantage: cutscenes with no subtitles won't be cropped. Disadvantage: as soon as subtitles do show up, black bar spawns/grows.
    //Constructor function comparison is for early-out for most windows
    if (pNewClass->ClassConstructor == &XModalWindow::InternalConstructor)
    {
        const wchar_t* const pszFullName = pNewClass->GetFullName();
        UClass* pReplacementClass = nullptr;
        if (wcscmp(pszFullName, L"Class HX.HXConWindowActive") == 0)
        {
            pReplacementClass = LoadClass<UObject>(nullptr, L"HXController.HXConWindowActive2", L"HXController", LOAD_Quiet | LOAD_NoWarn, nullptr);
        }
        else if (wcscmp(pszFullName, L"Class DeusEx.ConWindowActive") == 0)
        {
            pReplacementClass = LoadClass<UObject>(nullptr, L"DXController.ConWindowActive2", L"DXController", LOAD_Quiet | LOAD_NoWarn, nullptr);
        }
        if (pReplacementClass)
        {
            pNewClass = pReplacementClass;
        }
    }

    XWindow* const pNewWin = XWinThis.CreateNewWindow(pNewClass, &XWinThis, bShow);

    *(static_cast<XWindow** const>(Result)) = pNewWin;
}
