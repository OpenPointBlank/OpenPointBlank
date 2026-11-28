#include "i3OptPCH.h"
#include "i3OptGatherUpAttrSet.h"

#define GATHERUP_NEW_ATTRSET_NAME "GatherUp_AttrSet(%d)"
//#define GATHERUP_NEW_ATTRSET_NAME		"GatherUp_AttrSet"
#define PROPERTY_FIELD_EXCLUSION_ATTR "ExclusionAttr"

struct GATHER_ATTR
{
	i3RenderAttr* pAttr = nullptr;
	i3AttrSet* pNewGatherParent = nullptr;
	i3::vector<i3AttrSet*> ParentList; // 이와 같이처리되려면 GATHER_ATTR은 new/delete로 처리되어야 한다..
	INT32 nShareCnt = 0;               //	0이면  Unique
};

#define UNIQUE_COUNT 0

#define IS_SAME_ATTR(pDst, pSrc) _IsSameAttribute(pDst, pSrc)
#define IS_VALID_ATTR(pDst, pSrc) _IsValidAttribute(pAttrSet, pAttr)
#define IS_SHARED_ATTR(pGatherAttr) (pGatherAttr->nShareCnt > UNIQUE_COUNT)

static INT32 nAttrSetIndex = 0;
static i3AttrSet* g_AttrSet[256];

i3AttrSet* _NewAttrSet(const char* pszNodeName)
{
	char szTemp[256] = "";

	i3AttrSet* pNewNode = i3AttrSet::new_object_ref();
	I3ASSERT(pNewNode != nullptr);

	////////////////
	g_AttrSet[nAttrSetIndex] = pNewNode;

	sprintf(szTemp, pszNodeName, nAttrSetIndex++);

	pNewNode->SetName(szTemp);

	return pNewNode;
}

bool _IsSameAttribute(i3RenderAttr* pDstAttr, i3RenderAttr* pSrcAttr)
{
	I3ASSERT(pDstAttr != nullptr && pSrcAttr != nullptr);

	//	Attribute가 같다면
	if (pDstAttr->kind_of(pSrcAttr->meta()))
	{
		if (pDstAttr->IsSame(pSrcAttr)) return true;
	}

	return false;
}

bool _IsValidAttribute(i3AttrSet* pAttrSet, i3RenderAttr* pAttr)
{
	I3ASSERT(pAttrSet != nullptr && pAttr != nullptr);

	for (INT32 i = 0; i < pAttrSet->GetAttrCount(); i++)
	{
		i3RenderAttr* pCurAttr = pAttrSet->GetAttr(i);

		//	Attribute가 같다면
		if (_IsSameAttribute(pAttr, pCurAttr)) return true;
	}

	return false;
}

GATHER_ATTR* _GetGatherAttribute(i3::vector<GATHER_ATTR*>& GatherUpAttrList, i3RenderAttr* pTargetAttr)
{
	I3ASSERT(pTargetAttr != nullptr);

	for (size_t nStockCnt = 0; nStockCnt < GatherUpAttrList.size(); nStockCnt++)
	{
		GATHER_ATTR* pStock = GatherUpAttrList[nStockCnt];

		//	같은 Attribute가 이미 있다면
		if (_IsSameAttribute(pTargetAttr, pStock->pAttr))
		{
			return pStock;
		}
	}

	return nullptr;
}

bool _IsReadyGatherAttribute(i3::vector<GATHER_ATTR*>& GatherUpAttrList)
{

	for (size_t nStockCnt = 0; nStockCnt < GatherUpAttrList.size(); nStockCnt++)
	{
		GATHER_ATTR* pStock = GatherUpAttrList[nStockCnt];

		if (pStock->nShareCnt > 0) //	GatherUp이 필요한 Attr이 있다.
			return true;
	}

	return false;
}

bool _IsIncludeAttrSet(GATHER_ATTR* pDstGatherAttr, GATHER_ATTR* pSrcGatherAttr)
{
	//	pDstGatherAttr와 pSrcGatherAttr 순서 중요.
	//	pSrcGatherAttr가 pDstGatherAttr에 포함 될 수 있다면 true
	//	pSrcGatherAttr의 모든 AttrSet을 pDstGatherAttr가 포함할 수 있는지 판단한다.

	//	사용하고 있는 AttrSet 2개가 모두 동일한지 판단
	for (size_t i = 0; i < pSrcGatherAttr->ParentList.size(); i++)
	{
		bool ret = false;
		i3AttrSet* pSrcParentAttrSet = pSrcGatherAttr->ParentList[i];
		I3ASSERT(pSrcParentAttrSet != nullptr);

		//	하나라도 같은 AttrSet가 있는지 검사
		for (size_t j = 0; j < pDstGatherAttr->ParentList.size(); j++)
		{
			i3AttrSet* pDstParentAttrSet = pDstGatherAttr->ParentList[j];
			I3ASSERT(pDstParentAttrSet != nullptr);

			//	같은 부모 AttrSet이 있어야 한다.
			if (pSrcParentAttrSet == pDstParentAttrSet)
			{
				ret = true;
				break;
			}
		}

		if (!ret) // 하나라도 같은 부모 AttrSet있다. pSrcGatherAttr가 pDstGatherAttr에 포함될 수 없다.
			return false;
	}

	return true;
}

i3AttrSet* _GetShareGatherAttrSet(GATHER_ATTR* pGather, i3::vector<GATHER_ATTR*>& GatherAttrList)
{
	for (size_t i = 0; i < GatherAttrList.size(); i++)
	{
		GATHER_ATTR* pDiff = GatherAttrList[i];

		//	pGather를 포용하는 AttrSet인지 판단
		if (_IsIncludeAttrSet(pGather, pDiff))
		{
			//	같이 사용할 Gather용 AttrSet이다
			return pDiff->pNewGatherParent;
		}
	}

	//	같이 사용할 Gather용 AttrSet이 없다.
	return nullptr;
}

void _GetAttrsInList(i3AttrSet* pAttrSet, i3::vector<GATHER_ATTR*>& GatherAttrList, i3::vector<i3RenderAttr*>& OutList)
{
	for (size_t i = 0; i < GatherAttrList.size(); i++)
	{
		GATHER_ATTR* pGatherAttr = GatherAttrList[i];

		//	공유하는 Attr의 AttrSet 리스트를 뒤져서 pAttrSet과 같은 것을 찾는다.
		for (size_t j = 0; j < pGatherAttr->ParentList.size(); j++)
		{
			i3AttrSet* pParent = pGatherAttr->ParentList[j];

			if (pParent == pAttrSet)
			{ //	같다면 등록해둔다.
				OutList.push_back(pGatherAttr->pAttr);
				continue;
			}
		}
	}
}

/////////////////////////////////////////////////////////////////////////////////////////

I3_CLASS_INSTANCE(i3OptGatherUpAttrSet);

i3OptGatherUpAttrSet::i3OptGatherUpAttrSet(void)
{
	m_Class = CLASS_SCENEGRAPH;
	m_GatherUpAttrList.clear();
	m_ExclusionAttrList.clear();
}

void i3OptGatherUpAttrSet::Trace(i3Node* pRoot)
{
	m_AttrSetList.clear();
	m_GatherUpAttrList.clear();

	//	임시.. i3MaterialAttr은 문제 요지가 있어서 일단 제외 대상... komet
	m_ExclusionAttrList.push_back(i3MaterialAttr::static_meta());

	I3TRACE("\n============================================================\n");
	I3TRACE("[%s] GatherUp begin...\n\n", __FUNCTION__);

	for (size_t nItemCnt = 0; nItemCnt < m_ExclusionAttrList.size(); nItemCnt++)
	{
		i3ClassMeta* pExclusionClassMeta = m_ExclusionAttrList[nItemCnt];

		I3TRACE("- Exclusion GatherUp ClassMeta : '%s'\n", pExclusionClassMeta->class_name());
	}

	i3SceneOptimizer::Trace(pRoot);

	//	pRoot이하 포함된 모든 AttrSet을 가져온다.
	{
		i3Body* pBody = (i3Body*)i3Scene::FindNodeByExactType(pRoot, i3Body::static_meta());

		//	i3Body 예외 처리
		if (pBody != nullptr)
		{
			for (UINT32 i = 0; i < pBody->getLODCount(); i++)
			{
				i3LOD* pLOD = pBody->getLOD(i);
				i3Node* pValidTopNode = pLOD->getShapeNode();

				i3Scene::FindNodeByExactType(pValidTopNode, i3AttrSet::static_meta(), m_AttrSetList);

				//	모든 GatherUp 대상이 되는 Attribute 정보를 수집한다.
				_BuildGatherUpAttrList(pValidTopNode, m_GatherUpAttrList, true);

				if (_IsReadyGatherAttribute(m_GatherUpAttrList))
				{
					I3TRACE("\n@ i3LOD (%d) In Body\n", i);

					//	GatherUp
					_BuildGatherUp(pValidTopNode);
				}
				else
				{ //	할 필요가 없다.
					I3TRACE("\n@ i3LOD (%d) In Body is no need to gather up\n", i);
				}

				Destroy();
			}
		}
		//	그외 노드
		else
		{
			i3Scene::FindNodeByExactType(pRoot, i3AttrSet::static_meta(), m_AttrSetList);

			//	모든 GatherUp 대상이 되는 Attribute 정보를 수집한다.
			_BuildGatherUpAttrList(pRoot, m_GatherUpAttrList, true);

			if (_IsReadyGatherAttribute(m_GatherUpAttrList))
			{
				//	GatherUp
				_BuildGatherUp(pRoot);
			}
			else
			{ //	할 필요가 없다.
				I3TRACE("\nNo need to gather up\n\n");
			}

			Destroy();
		}
	}

	//i3ElementBase::DumpObjects();

	I3TRACE("\n[%s] GatherUp end...\n", __FUNCTION__);
	I3TRACE("============================================================\n");
}

void i3OptGatherUpAttrSet::Destroy(void)
{
	for (size_t i = 0; i < m_GatherUpAttrList.size(); i++)
	{
		GATHER_ATTR* pStockAttr = m_GatherUpAttrList[i];

		//		I3_SAFE_RELEASE( pStockAttr->pParentList);
		//		I3MEM_SAFE_FREE( pStockAttr);
		delete pStockAttr;
	}

	m_GatherUpAttrList.clear();
	m_AttrSetList.clear();
}

void i3OptGatherUpAttrSet::SetProperty(char* pszFieldName, char* pszValue)
{
	if (i3::generic_is_iequal(pszFieldName, PROPERTY_FIELD_EXCLUSION_ATTR))
	{
		i3ClassMeta* pMeta =
		    i3ClassMetaSystem::i()->find_class_meta(pszValue); // i3ClassMeta::FindClassMetaByName( pszValue);

		if (pMeta != nullptr)
		{
			if (pMeta->kind_of(i3RenderAttr::static_meta()))
			{
				// GatherUp 제외 대상 ClassMeta 등록
				m_ExclusionAttrList.push_back(pMeta);
			}
			else
			{
				I3TRACE("WARNING! (%s) is not support class meta. Must be an order of RenderAttr class.\n", pszValue);
			}
		}
		else
		{
			I3TRACE("WARNING! (%s) is not support class meta. Must be an order of RenderAttr class.\n", pszValue);
		}
	}
	else
	{
		I3TRACE("WARNING! Invalid field (%s).\n", pszFieldName);
	}
}

/////////////////////////////////////////////////////////////////////////////////////////////////////////

void i3OptGatherUpAttrSet::_BuildGatherUpAttrList(i3Node* pRoot, i3::vector<GATHER_ATTR*>& OutList, bool bRecursive)
{ //	AttrSet에 포함된 모든 Attribute의 정보를 모아 반환한다. (메모리 생성)
	if (i3::kind_of<i3AttrSet*>(pRoot))
	{
		i3AttrSet* pAttrSet = (i3AttrSet*)pRoot;

		const i3::vector<i3RenderAttr*>& Attrs = pAttrSet->GetAttrs();
		//I3ASSERT( pAttrs != nullptr);

		//	AttrSet의 모든 Attriburte 체크
		for (size_t i = 0; i < Attrs.size(); i++)
		{
			bool bSkip = false;
			i3RenderAttr* pTargetAttr = Attrs[i];

			//	GatherUp List 등록중에 제외되는 ClassMeta는 등록하지 않도록
			for (size_t nItemCnt = 0; nItemCnt < m_ExclusionAttrList.size(); nItemCnt++)
			{
				i3ClassMeta* pExclusionClassMeta = m_ExclusionAttrList[nItemCnt];

				if (pTargetAttr->kind_of(pExclusionClassMeta))
				{
					bSkip = true;
					break;
				}
			}

			if (bSkip == true) continue;

			//	GatherList에 동일한게 있다면 ShareCnt만 증가하고 새로운 것이라면 추가
			GATHER_ATTR* pStockAttr = _GetGatherAttribute(OutList, pTargetAttr);

			//	공유한다
			if (pStockAttr != nullptr)
			{
				pStockAttr->nShareCnt++; //	 0이상은 공유하는 Attr 횟수다
			}
			//	새로운 Attribute 추가
			else
			{
				//	pStockAttr = (GATHER_ATTR *) i3MemAlloc( sizeof( GATHER_ATTR));
				pStockAttr = new GATHER_ATTR;
				pStockAttr->pAttr = pTargetAttr;
				pStockAttr->pNewGatherParent = nullptr;
				pStockAttr->nShareCnt = UNIQUE_COUNT; //	0 이면 Unique한 것이다.

				OutList.push_back(pStockAttr);

				I3TRACE("[BuildList] STOCK ATTR : (%s)\n", pTargetAttr->meta()->class_name());
			}

			pStockAttr->ParentList.push_back(pAttrSet);
		}
	}

	//	Child
	if (bRecursive)
	{
		for (INT32 idx = 0; idx < pRoot->GetChildCount(); idx++)
		{
			i3Node* pCurNode = pRoot->GetChild(idx);

			_BuildGatherUpAttrList(pCurNode, OutList, bRecursive);
		}
	}
}

void i3OptGatherUpAttrSet::_BuildGatherUp(i3Node* pRoot)
{
	//	List의 Attr들을 ShareCnt에 따라 오름차순 정렬한다.
	_SortGatherUpListByShareCnt(true);

	for (size_t i = 0; i < m_GatherUpAttrList.size(); i++)
	{
		GATHER_ATTR* pGatherAttr = m_GatherUpAttrList[i];

		i3AttrSet* pNewGatherAttrSet = nullptr;
		i3Node* pCommonParent = _GetCommonParent(pGatherAttr->ParentList);

		if (pCommonParent == nullptr) continue; //	공통된 부모가 없으므로 스킵

		//	이미 사용하고 있는지 검사하고 가져온다.
		pGatherAttr->pNewGatherParent = pNewGatherAttrSet = _GetShareGatherAttrSet(pGatherAttr, m_GatherUpAttrList);

		//	새로운 AttrSet
		if (pGatherAttr->pNewGatherParent == nullptr)
		{ //	같이 사용할 수 있는 AttrSet이 없으므로 새로 생성
			pGatherAttr->pNewGatherParent = _NewAttrSet(GATHERUP_NEW_ATTRSET_NAME);

			pNewGatherAttrSet = pGatherAttr->pNewGatherParent;

			//	pCommonParent과 Child 사이에 pNewGatherAttrSet를 삽입한다.
			_InsertToBetweenNode(pCommonParent, pNewGatherAttrSet);

			I3TRACE("\nNEW GATHER ATTRSET : %s\n", pNewGatherAttrSet->GetName());
		}
		//	AttrSet 공유
		else
		{
			I3TRACE("\nSHARED GATHER ATTRSET : %s\n", pNewGatherAttrSet->GetName());
		}

		//	공유하는 Attribute이라면
		if (IS_SHARED_ATTR(pGatherAttr))
		{
			//	Gather AttrSet에 공유하는 Attribute가 없다면 추가
			if (!_IsValidAttribute(pNewGatherAttrSet, pGatherAttr->pAttr))
			{
				pNewGatherAttrSet->AddAttr(pGatherAttr->pAttr);

				//	원본 AttrSet에 있는 원본 Attr 삭제
				for (size_t i = 0; i < pGatherAttr->ParentList.size(); i++)
				{
					i3AttrSet* pSrcAttrSet = pGatherAttr->ParentList[i];
					i3RenderAttr* pDeleteAttr = pSrcAttrSet->FindAttr(pGatherAttr->pAttr->meta());

					if (pDeleteAttr != nullptr) pSrcAttrSet->RemoveAttr(pDeleteAttr);
				}

				I3TRACE("- GATHER ATTR(%d) : '%s' \n", pGatherAttr->nShareCnt,
				        pGatherAttr->pAttr->meta()->class_name());
			}
		}
		//	Unique한 Attribute이라면
		else
		{
			I3TRACE("- UNIQUE ATTR (%d) : '%s'\n", pGatherAttr->nShareCnt, pGatherAttr->pAttr->meta()->class_name());
		}
	}

	/////////////////////////////////////////////////////

	I3TRACE("\n<< MOVE ATTRSET\n");

	//	List의 Attr들을 ShareCnt에 따라 내림차순 정렬한다.
	_SortGatherUpListByShareCnt(false);

	//	기존 AttrSet이 들어갈 NewAttrSet을 정해서 넣는다.
	for (size_t i = 0; i < m_AttrSetList.size(); i++)
	{
		i3AttrSet* pSrcAttrSet = (i3AttrSet*)m_AttrSetList[i];

		I3TRACE("\n[%s]\n", pSrcAttrSet->GetName());

		bool bMoveTo = false;
		i3::vector<i3RenderAttr*> GetAttrList;
		i3AttrSet* pTopParent = nullptr;
		i3AttrSet* pNewParent = nullptr;

		GetAttrList.clear();

		//	부모 i3AttrSet중 최상위를 찾는다. (최상위 AttrSet부터 검색하기 위해)
		{
			bool bSearch = false;
			i3Node* pTemp = pSrcAttrSet->GetParent();

			if (pTemp != nullptr) bSearch = true;

			while (bSearch)
			{
				if (i3::kind_of<i3AttrSet*>(pTemp)) //	AttrSet만이 Top이 된다.
					pTopParent = (i3AttrSet*)pTemp;

				pTemp = pTemp->GetParent();

				if (pTemp != nullptr)
				{
					if (!i3::kind_of<i3AttrSet*>(pTemp)) bSearch = false;
				}
				else
				{
					bSearch = false;
				}
			}

			if (pTopParent == nullptr) continue;
		}

		//	pSrcAttrSet를 부모로 하는 공유 Attr들을 m_GatherUpAttrList에서 가져온다.
		_GetAttrsInList(pSrcAttrSet, m_GatherUpAttrList, GetAttrList);

		for (size_t cnt = 0; cnt < GetAttrList.size(); cnt++)
		{
			INT32 nChildIdx = 0;
			i3RenderAttr* pCompareAttr = GetAttrList[cnt];

			I3TRACE("- COMPARE ATTR : '%s' in (%s) ", pCompareAttr->meta()->class_name(), pSrcAttrSet->GetName());

			//	AttrSet에 pCompareAttr가 있는지 검사
			while (!_IsValidAttribute(pTopParent, pCompareAttr) && (pTopParent->GetChildCount() > 0))
			{
				i3Node* pChild = pTopParent->GetChild(nChildIdx);

				//	하위 AttrSet으로 내려간다.
				if (i3::kind_of<i3AttrSet*>(pChild) && pSrcAttrSet != pChild)
				{
					pTopParent = (i3AttrSet*)pChild;
					nChildIdx = 0;
				}
				else
				{
					if (nChildIdx < pTopParent->GetChildCount() - 1)
					{
						nChildIdx++;
					}
					else //	더이상 하위가 없다.
					{
						bMoveTo = true;

						break;
					}
				}
			}

			if (!bMoveTo)
			{
				pNewParent = pTopParent;

				I3TRACE("@ Compare find in (%s)\n", pTopParent->GetName());
			}
			else
				I3TRACE("@ Not find\n");
		}

		//	pSrcAttrSet을 상위(pNewParent)로 옮긴다.
		if (bMoveTo)
		{
			i3Node* pMoveNode = (i3Node*)pSrcAttrSet;

			if (pMoveNode->GetParent() != nullptr)
			{ //	이동해야하는 AttrSet 부모가 i3BoneRef나 i3Transform 이면 함께 딸려가도록
				if (i3::kind_of<i3BoneRef*>(pMoveNode->GetParent()) ||
				    i3::kind_of<i3Transform*>(pMoveNode->GetParent()))
				{
					pMoveNode = pMoveNode->GetParent();
				}
			}

			//	pNewParent로 이동
			if (pMoveNode != nullptr && pNewParent != nullptr)
			{
				pMoveNode->ChangeParent(pNewParent);

				I3TRACE("- MOVE ATTRSET : '%s' TO (%s) Child\n", pMoveNode->GetName(), pNewParent->GetName());
			}
			else
				I3TRACE("- DON'T MOVE ATTRSET : %s\n", pMoveNode->GetName());
		}
		else
			I3TRACE("- DON'T MOVE ATTRSET : %s\n", pSrcAttrSet->GetName());
	}
}

void i3OptGatherUpAttrSet::_SortGatherUpListByShareCnt(bool bAscending)
{
	bool bSwap = false;
	INT32 nCnt = INT32(m_GatherUpAttrList.size());

	if (bAscending)
		I3TRACE("\n(Ascending Sort GatherList)\n");
	else
		I3TRACE("\n(Descending Sort GatherList)\n");

	for (INT32 i = 0; i < nCnt - 1; i++)
	{
		GATHER_ATTR* pSrcAttr = m_GatherUpAttrList[i];

		for (INT32 j = i; j < nCnt; j++)
		{
			GATHER_ATTR* pDstAttr = m_GatherUpAttrList[j];

			if (pSrcAttr == pDstAttr) continue;

			if (bAscending)
			{ //	오름차순 정렬
				if (pSrcAttr->nShareCnt > pDstAttr->nShareCnt)
					bSwap = true;
				else
					bSwap = false;
			}
			else
			{ //	내림차순 정렬
				if (pSrcAttr->nShareCnt < pDstAttr->nShareCnt)
					bSwap = true;
				else
					bSwap = false;
			}

			if (bSwap)
			{
				m_GatherUpAttrList.erase(m_GatherUpAttrList.begin() + i);
				m_GatherUpAttrList.insert(m_GatherUpAttrList.begin() + i, pDstAttr);

				m_GatherUpAttrList.erase(m_GatherUpAttrList.begin() + j);
				m_GatherUpAttrList.insert(m_GatherUpAttrList.begin() + j, pSrcAttr);

				pSrcAttr = m_GatherUpAttrList[i];
			}
		}
	}

	for (size_t i = 0; i < m_GatherUpAttrList.size(); i++)
	{
		GATHER_ATTR* pSrcAttr = m_GatherUpAttrList[i];
		if (pSrcAttr) I3TRACE("STOCK ATTR (%d) : (%s)\n", pSrcAttr->nShareCnt, pSrcAttr->pAttr->meta()->class_name());
	}
}

bool i3OptGatherUpAttrSet::_IsContact(i3Node* pForefatherNode, i3Node* pOffspringNode)
{
	i3Node* pParentNode = pOffspringNode->GetParent();
	while (pForefatherNode != pParentNode)
	{
		pParentNode = pParentNode->GetParent();

		if (pParentNode == nullptr)
			return false;
		else if (i3::kind_of<i3Body*>(pParentNode) || i3::kind_of<i3LOD*>(pParentNode))
			return false;
	}

	return true;
}

bool i3OptGatherUpAttrSet::_IsCommonContact(i3Node* pCheckNode, i3::vector<i3AttrSet*>& NodeList)
{
	for (size_t cnt = 0; cnt < NodeList.size(); cnt++)
	{
		i3Node* pNode = (i3Node*)NodeList[cnt];

		if (!_IsContact(pCheckNode, pNode)) return false;
	}

	return true;
}

i3Node* i3OptGatherUpAttrSet::_GetCommonParent(i3::vector<i3AttrSet*>& NodeList)
{ //	공통된 부모를 찾는다.
	i3Node* pCompareParent = nullptr;
	i3Node* pCommonParent = nullptr;

	for (size_t cnt = 0; cnt < NodeList.size(); cnt++)
	{
		i3Node* pNode = NodeList[cnt];
		pCompareParent = pNode->GetParent();

		//	최종적으로 공통된 부모를 찾는다.
		while (!_IsCommonContact(pCompareParent, NodeList))
		{
			pCompareParent = pCompareParent->GetParent();

			if (pCompareParent == nullptr) break;
		}

		pCommonParent = pCompareParent;
	}

	return pCommonParent;
}

bool i3OptGatherUpAttrSet::_InsertToBetweenNode(i3Node* pDst, i3Node* pSrc)
{
	if (pDst->IsChild(pSrc)) return true;

	if (pSrc != pDst)
	{
		while (pDst->GetChildCount() > 0)
		{
			i3Node* pChild = pDst->GetChild(0);
			pChild->ChangeParent(pSrc);
		}

		pDst->AddChild(pSrc);

		return true;
	}

	return false;
}
