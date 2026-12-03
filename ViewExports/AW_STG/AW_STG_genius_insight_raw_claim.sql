
CREATE VIEW [genius_insight].[raw_claim]
AS

/**********************************************************************************
**		Name:	[genius_insight].raw_claim
**		Desc:	Used as the source for the genius claim etl.
**
**		Date:			Author:			Description:
**		----------		-----------		--------------------------------------
**		05/31/2012		Jeff Devine		Initial version 
**		
**********************************************************************************/

SELECT 
    FAFANO, 
    FAFAMS, -- as CLM_TYPE_CD,
    FAFANG, -- as NRTV_GRP_CD,
    FAFAMR, --, 
    FAFATL, -- as CLM_NAME,
    FAFADL, -- as DT_LOSS_FROM,
    FAFADT, -- as DT_LOSS_TO,
    FAFADQ, -- as DT_LOSS_QUAL_CD,
    FAFADE, -- as EVNT_DT,
    FAFADA, -- as ADVSD_DT,
    FAFAAD, -- as ATTACH_DT,
    FAFACC, -- as CLMT_CD,
    FAFAIN, -- as ASSRD_CD,
    FAFAHC, -- as CLM_HNDLR_CD,
    FAFALB, -- as LOSS_BRKR_CD,
    FAFAAC, -- as LOSS_AREA_CD, 
    FAFA1L, -- as LOSS_CAUSE_CD,
    FAFA2L, -- as LOSS_ANLYS2_CD,
    FAFA3L, -- as LOSS_ANLYS3_CD,
    FAFA4L, -- as LOSS_ANLYS4_CD,
    FAFA1C, -- as LVL1_CAT_CD, 
    FAFA2C, -- as LVL2_CAT_CD,
    FAFA3C, -- as LVL3_CAT_CD, 
    FAFAHB, -- as HNDL_BRANCH_CD , 
    FAFALM, -- as DT_LAST_MVMT, 
    FAFALS, -- as DT_LAST_SEEN, 
    FAFARN, -- as NEXT_REV_DT, 
    FAFADU, -- as DT_LAST_UPDT, 
    FAFAL1, --  as orgn_branch_cd concat
    FAFAV1, --  as ORGN_BRANCH_CD,  
    FAFAL2, --
    FAFAV2, --   as SBRGTN_CD, concat with previous
    FAFAL3, --
    FAFAV3, --  as DNL_REASON_CD, conact with previous
    FAFAL4, --
    FAFAV4, --  as ACTN_CD, concat with previous
    FAFAL5, -- as CLM_HNDLR_CD , 
    FAFAL6, --+
    FAFAV6, -- as INTGRTD_OCC_CD,  concat with previous
    FAFAUU, -- as USR_LAST_UPDT_CD, 
    FAFADC, -- as EMP_CLM_HNDLR_CD , 
    FAFANU, -- as master number
    FAFASE, -- as master sequence 
    FAFAAQ,
    source_key
    --,
    --FAFBSS	-- as section sequence 
FROM 
    AW_SRC.[genius_insight].ZKFADF00_ClaimMaster c
    CROSS JOIN INSIGHT.dbo.sources s 
    WHERE s.source_name = 'genius'
                


