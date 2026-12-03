-- Database: AW_STG
-- Schema: actuarial
-- Procedure: usp_load_sas_claims


CREATE PROCEDURE [actuarial].[usp_load_sas_claims]
AS

	/*****************************************************************************
	*		Name:	actuarial.usp_load_sas_claims
	*		Desc:	Loads claim fact tables used by the actuaries inside of SAS
	*		Tables:  
	*			actuarial.SAS_Claims
	*
	*		Date:		Author:			Description:
	*		----------	------------	---------------------------------------
	*		08/02/2011	Jeff Devine		Initial version
	*		08/05/2011	Jeff Devine		Updated to new template
	*		6/5/12		rmm				added indexes for [MAP_CLM_EDW] / [RS_DIRECT_CLAIM]
			6/11/12		rmm				added stats for [MAP_CLM_EDW]
			6/12/12		rm				added stats for MAP_CLM_EDW and index for ATT_PLCY_SECT_DET_EDW
			1/30/13		tap				move index and stats to usp_drw_post_build_updates proc
	*	   09/02/2014	Robert Mc Gonigle  Moving Actuarial SAS procs to AW_STG.
	*                                  Kanban #1217. AccuRev 905. INC0168107, CCB #4025.
  			29-Jul-2015			tq				removed filter on program business
	**    15/04/2019	Robert Mc Gonigle  Exclude Websure claims that have the old format claim names.
	**                                   Jira WEB-176.
	**    03/06/2020   Jerry Fernandez  Added extra fields for original currency. (EDW-4042)
	**    06/06/2022   Punna Reddy       Add column "Claim Title Extension" to SAS table <SAS_Claims> SD-192871
	*		2023-03-27	Maxwell Hill	Add columns ProdDeptNm,LOB
	*		2023-03-28	Maxwell Hill	Add column IncidentDesc, add isnull to retained flag check
	*
	******************************************************************************/

    SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
	
    DECLARE @v_process_name VARCHAR(100) ,
        @v_last_processed_event_id BIGINT ,
        @v_max_event_id BIGINT ,
        @v_process_start_datetime DATETIME ,
        @v_process_end_datetime DATETIME ,
        @v_rows_processed BIGINT ,
        @v_data_datetime DATETIME ,
        @v_user_message VARCHAR(8000) ,
        @v_error INT ,
        @v_error_severity INT ,
        @v_error_state INT ,
        @v_object_name VARCHAR(50)

    SET @v_error = 0
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION 
		
			-- Truncate table
			TRUNCATE TABLE AW_STG.actuarial.SAS_Claims
 
			-- Load table
		INSERT INTO AW_STG.actuarial.SAS_Claims
           ([PlcyNbr],ProdDeptNm,LOB,[QuoteNbr],[ClmMstrRef],[ClmSrc],[ClmNm],[ActionCode],[ClmHandler],[Claimant],[ClmStatus],[EventDate],[DateOfLoss],[AccidentYear],[AdvisedDt],[RptPeriod],[ClmTxnASLOB],[L1CatCode]
			,[L1CatNm],[L2CatCd],[L2CatNm],[L3CatCd],[L3CatNm],[LossAreaCd],[LossAreaNm],[OrigCurrCd],IncidentDesc,LossCauseName,[GrossLossALAEPdUSD],[GrossLossALAEPdORIG],[CededLossALAEPdUSD],[CededLossALAEPdORIG],[GrossLossALAERsvUSD]
			,[GrossLossALAERsvORIG],[CededLossALAERsvUSD],[CededLossALAERsvORIG],[GrossALAEPdUSD],[GrossALAEPdORIG],[CededALAEPdUSD],[CededALAEPdORIG],[GrossALAERsvUSD],[GrossALAERsvORIG],[CededALAERsvUSD],[CededALAERsvORIG]
			,[GrossDEFPdUSD],[GrossDEFPdORIG],[CededDEFPdUSD],[CededDEFPdORIG],[GrossDEFRsvUSD],[GrossDEFRsvORIG],[CededDEFRsvUSD],[CededDEFRsvORIG],[GrossExpPdUSD],[GrossExpPdORIG],[CededExpPdUSD],[CededExpPdORIG]
			,[GrossExpRsvUSD],[GrossExpRsvORIG],[CededExpRsvUSD],[CededExpRsvORIG],[GrossIndPdUSD],[GrossIndPdORIG],[CededIndPdUSD],[CededIndPdORIG],[GrossIndRsvUSD],[GrossIndRsvORIG],[CededIndRsvUSD],[CededIndRsvORIG]
			,[GrossLegPdUSD],[GrossLegPdORIG],[CededLegPdUSD],[CededLegPdORIG],[GrossLegRsvUSD],[GrossLegRsvORIG],[CededLegRsvUSD],[CededLegRsvORIG],[GrossLitPdUSD],[GrossLitPdORIG],[CededLitPdUSD],[CededLitPdORIG]
			,[GrossLitRsvUSD],[GrossLitRsvORIG],[CededLitRsvUSD],[CededLitRsvORIG],[GrossSalPdUSD],[GrossSalPdORIG],[CededSalPdUSD],[CededSalPdORIG],[GrossSalRsvUSD],[GrossSalRsvORIG],[CededSalRsvUSD],[CededSalRsvORIG]
			,[GrossSubPdUSD],[GrossSubPdORIG],[CededSubPdUSD],[CededSubPdORIG],[GrossSubRsvUSD],[GrossSubRsvORIG],[CededSubRsvUSD],[CededSubRsvORIG],[ClaimTitleExtension])
   SELECT   
		  	T1.PLCY_NBR AS PlcyNbr
		  , T1.PLCY_PROD_DEPT_NAME AS ProdDeptNm 
		  , T1.PLCY_LOB_NAME AS LOB 
          , CAST(NULL AS VARCHAR(200)) AS QuoteNbr
          , MAP_CLM.CLM_MSTR_REF AS ClmMstrRef
          , MAP_CLM.CLAIM_SOURCE AS ClmSrc
          , MAP_CLM.CLM_NAME AS ClmNm
          , MAP_CLM.ACTN_CD_SUBSTRING AS ActionCode
          , MAP_CLM.CLM_HNDLR_NAME AS ClmHandler
          , MAP_CLM.CLAIMANT_NAME AS Claimant
          , MAP_CLM.CLM_STAT_NAME AS ClmStatus
          , MAP_CLM.EVNT_DT AS EventDate
          , MAP_CLM.DT_LOSS_FROM AS DateOfLoss
          , YEAR(MAP_CLM.DT_LOSS_FROM) AS AccidentYear
          , MAP_CLM.ADVSD_DT AS AdvisedDt
          , MAP_TIME_REPORTINGDATE.YEAR_CODE + '/' + CASE WHEN LEN(MAP_TIME_REPORTINGDATE.MONTH_OF_YEAR_CODE) = 2
                                                          THEN MAP_TIME_REPORTINGDATE.MONTH_OF_YEAR_CODE
                                                          ELSE '0' + MAP_TIME_REPORTINGDATE.MONTH_OF_YEAR_CODE
                                                     END AS RptPeriod
          , RS_Direct_Claims.CLM_TXN_ASLOB AS ClmTxnASLOB
          , MAP_CLM.LVL1_CAT_CD AS L1CatCode
          , MAP_CLM.LVL1_CAT_NAME AS L1CatNm
          , MAP_CLM.LVL2_CAT_CD AS L2CatCd
          , MAP_CLM.LVL2_CAT_NAME AS L2CatNm
          , MAP_CLM.LVL3_CAT_CD AS L3CatCd
          , MAP_CLM.LVL3_CAT_NAME AS L3CatNm
          , MAP_CLM.LOSS_AREA_CD AS LossAreaCd
          , MAP_CLM.LOSS_AREA_NAME AS LossAreaNm
          , MAP_ORIGINAL_CURRENCY.ORIG_CURR_CD AS OrigCurrCd
		  , MAP_CLM.INCIDENT_DESC AS IncidentDesc
		  , MAP_CLM.[LOSS_CAUSE_NAME] AS LossCauseName
          , SUM(RS_Direct_Claims.CLM_PD_USD) AS	GrossLossALAEPdUSD		
		  , SUM(RS_Direct_Claims.CLM_PD_ORIG) AS GrossLossALAEPdORIG
		  , SUM(RS_Direct_Claims.CLM_PD_RI_USD) AS CededLossALAEPdUSD		
		  , SUM(RS_Direct_Claims.CLM_PD_RI_ORIG) AS	CededLossALAEPdORIG
		  , SUM(RS_Direct_Claims.CLM_RES_USD) AS GrossLossALAERsvUSD	
		  , SUM(RS_Direct_Claims.CLM_RES_ORIG) AS GrossLossALAERsvORIG	
		  , SUM(RS_Direct_Claims.CLM_RES_RI_USD) AS CededLossALAERsvUSD		
		  , SUM(RS_Direct_Claims.CLM_RES_RI_ORIG) AS CededLossALAERsvORIG
		  , SUM(RS_Direct_Claims.CLM_ALAE_PD_USD) AS GrossALAEPdUSD			
		  , SUM(RS_Direct_Claims.CLM_ALAE_PD_ORIG) AS GrossALAEPdORIG
		  , SUM(RS_Direct_Claims.CLM_ALAE_PD_RI_USD) AS CededALAEPdUSD			
		  , SUM(RS_Direct_Claims.CLM_ALAE_PD_RI_ORIG) AS CededALAEPdORIG
		  , SUM(RS_Direct_Claims.CLM_ALAE_RES_USD) AS GrossALAERsvUSD			
		  , SUM(RS_Direct_Claims.CLM_ALAE_RES_ORIG) AS GrossALAERsvORIG
		  , SUM(RS_Direct_Claims.CLM_ALAE_RES_RI_USD) AS CededALAERsvUSD			
		  , SUM(RS_Direct_Claims.CLM_ALAE_RES_RI_ORIG) AS CededALAERsvORIG
		  , SUM(RS_Direct_Claims.CLM_DEF_PD_USD) AS	GrossDEFPdUSD			
		  , SUM(RS_Direct_Claims.CLM_DEF_PD_ORIG) AS GrossDEFPdORIG
		  , SUM(RS_Direct_Claims.CLM_DEF_PD_RI_USD) AS CededDEFPdUSD			
		  , SUM(RS_Direct_Claims.CLM_DEF_PD_RI_ORIG) AS CededDEFPdORIG
		  , SUM(RS_Direct_Claims.CLM_DEF_RES_USD) AS GrossDEFRsvUSD			
		  , SUM(RS_Direct_Claims.CLM_DEF_RES_ORIG) AS GrossDEFRsvORIG
		  , SUM(RS_Direct_Claims.CLM_DEF_RES_RI_USD) AS	CededDEFRsvUSD			
		  , SUM(RS_Direct_Claims.CLM_DEF_RES_RI_ORIG) AS CededDEFRsvORIG
		  , SUM(RS_Direct_Claims.CLM_EXP_PD_USD) AS	GrossExpPdUSD			
		  , SUM(RS_Direct_Claims.CLM_EXP_PD_ORIG) AS GrossExpPdORIG
		  , SUM(RS_Direct_Claims.CLM_EXP_PD_RI_USD) AS CededExpPdUSD			
		  , SUM(RS_Direct_Claims.CLM_EXP_PD_RI_ORIG) AS CededExpPdORIG
		  , SUM(RS_Direct_Claims.CLM_EXP_RES_USD) AS GrossExpRsvUSD			
		  , SUM(RS_Direct_Claims.CLM_EXP_RES_ORIG) AS GrossExpRsvORIG
		  , SUM(RS_Direct_Claims.CLM_EXP_RES_RI_USD) AS CededExpRsvUSD			
		  , SUM(RS_Direct_Claims.CLM_EXP_RES_RI_ORIG) AS CededExpRsvORIG
		  , SUM(RS_Direct_Claims.CLM_IND_PD_USD) AS	GrossIndPdUSD			
		  , SUM(RS_Direct_Claims.CLM_IND_PD_ORIG) AS GrossIndPdORIG
		  , SUM(RS_Direct_Claims.CLM_IND_PD_RI_USD) AS CededIndPdUSD			
		  , SUM(RS_Direct_Claims.CLM_IND_PD_RI_ORIG) AS CededIndPdORIG
		  , SUM(RS_Direct_Claims.CLM_IND_RES_USD) AS GrossIndRsvUSD			
		  , SUM(RS_Direct_Claims.CLM_IND_RES_ORIG) AS GrossIndRsvORIG
		  , SUM(RS_Direct_Claims.CLM_IND_RES_RI_USD) AS CededIndRsvUSD			
		  , SUM(RS_Direct_Claims.CLM_IND_RES_RI_ORIG) AS CededIndRsvORIG
		  , SUM(RS_Direct_Claims.CLM_LEG_PD_USD) AS	GrossLegPdUSD			
		  , SUM(RS_Direct_Claims.CLM_LEG_PD_ORIG) AS GrossLegPdORIG
		  , SUM(RS_Direct_Claims.CLM_LEG_PD_RI_USD) AS CededLegPdUSD			
		  , SUM(RS_Direct_Claims.CLM_LEG_PD_RI_ORIG) AS CededLegPdORIG
		  , SUM(RS_Direct_Claims.CLM_LEG_RES_USD) AS GrossLegRsvUSD			
		  , SUM(RS_Direct_Claims.CLM_LEG_RES_ORIG) AS GrossLegRsvORIG
		  , SUM(RS_Direct_Claims.CLM_LEG_RES_RI_USD) AS CededLegRsvUSD			
		  , SUM(RS_Direct_Claims.CLM_LEG_RES_RI_ORIG) AS CededLegRsvORIG
		  , SUM(RS_Direct_Claims.CLM_LIT_PD_USD) AS	GrossLitPdUSD			
		  , SUM(RS_Direct_Claims.CLM_LIT_PD_ORIG) AS GrossLitPdORIG
		  , SUM(RS_Direct_Claims.CLM_LIT_PD_RI_USD) AS CededLitPdUSD			
		  , SUM(RS_Direct_Claims.CLM_LIT_PD_RI_ORIG) AS CededLitPdORIG
		  , SUM(RS_Direct_Claims.CLM_LIT_RES_USD) AS GrossLitRsvUSD			
		  , SUM(RS_Direct_Claims.CLM_LIT_RES_ORIG) AS GrossLitRsvORIG
		  , SUM(RS_Direct_Claims.CLM_LIT_RES_RI_USD) AS	CededLitRsvUSD			
		  , SUM(RS_Direct_Claims.CLM_LIT_RES_RI_ORIG) AS CededLitRsvORIG
		  , SUM(RS_Direct_Claims.CLM_SAL_PD_USD) AS	GrossSalPdUSD			
		  , SUM(RS_Direct_Claims.CLM_SAL_PD_ORIG) AS GrossSalPdORIG
		  , SUM(RS_Direct_Claims.CLM_SAL_PD_RI_USD) AS CededSalPdUSD			
		  , SUM(RS_Direct_Claims.CLM_SAL_PD_RI_ORIG) AS CededSalPdORIG
		  , SUM(RS_Direct_Claims.CLM_SAL_RES_USD) AS GrossSalRsvUSD			
		  , SUM(RS_Direct_Claims.CLM_SAL_RES_ORIG) AS GrossSalRsvORIG
		  , SUM(RS_Direct_Claims.CLM_SAL_RES_RI_USD) AS CededSalRsvUSD			
		  , SUM(RS_Direct_Claims.CLM_SAL_RES_RI_ORIG) AS CededSalRsvORIG
		  , SUM(RS_Direct_Claims.CLM_SUB_PD_USD) AS	GrossSubPdUSD			
		  , SUM(RS_Direct_Claims.CLM_SUB_PD_ORIG) AS GrossSubPdORIG
		  , SUM(RS_Direct_Claims.CLM_SUB_PD_RI_USD) AS CededSubPdUSD			
		  , SUM(RS_Direct_Claims.CLM_SUB_PD_RI_ORIG) AS CededSubPdORIG
		  , SUM(RS_Direct_Claims.CLM_SUB_RES_USD) AS GrossSubRsvUSD			
		  , SUM(RS_Direct_Claims.CLM_SUB_RES_ORIG) AS GrossSubRsvORIG
		  , SUM(RS_Direct_Claims.CLM_SUB_RES_RI_USD) AS	CededSubRsvUSD			
		  , SUM(RS_Direct_Claims.CLM_SUB_RES_RI_ORIG) AS CededSubRsvORIG
		  , CLM_TITLE_EXTN2.Note AS ClaimTitleExtension
   FROM     ( ( SELECT  MAP_CLM.BE_ID AS BE_ID
                      , MAP_CLM.CLM_STAT_NAME AS CLM_STAT_NAME
                      , MAP_CLM.LOSS_AREA_NAME AS LOSS_AREA_NAME
                      , MAP_CLM.LOSS_AREA_CD AS LOSS_AREA_CD
                      , MAP_CLM.LVL1_CAT_NAME AS LVL1_CAT_NAME
                      , MAP_CLM.LVL1_CAT_CD AS LVL1_CAT_CD
                      , MAP_CLM.LVL2_CAT_NAME AS LVL2_CAT_NAME
                      , MAP_CLM.LVL2_CAT_CD AS LVL2_CAT_CD
                      , MAP_CLM.LVL3_CAT_NAME AS LVL3_CAT_NAME
                      , MAP_CLM.LVL3_CAT_CD AS LVL3_CAT_CD
                      , MAP_CLM.CLM_HNDLR_NAME AS CLM_HNDLR_NAME
                      , MAP_CLM.CLM_NAME AS CLM_NAME
                      , MAP_CLM.EVNT_DT AS EVNT_DT
                      , MAP_CLM.DT_LOSS_FROM AS DT_LOSS_FROM
                      , MAP_CLM.ADVSD_DT AS ADVSD_DT
                      , MAP_CLM.CLM_MSTR_REF AS CLM_MSTR_REF
                      , MAP_CLM.CLAIMANT_NAME AS CLAIMANT_NAME
                      , MAP_CLM.MSTR_PLCY_PARENT AS MSTR_PLCY_PARENT
                      , SUBSTRING(MAP_CLM.ACTN_CD , 3 , 1) AS ACTN_CD_SUBSTRING
                      , MAP_CLM.CLAIM_SOURCE AS CLAIM_SOURCE
					  , MAP_CLM.INCIDENT_DESC
					  , MAP_CLM.[LOSS_CAUSE_NAME]
                FROM    EDW_PREPROD.dbo.MAP_CLM_EDW MAP_CLM
                WHERE   MAP_CLM.clm_mstr_ref <> '-9999' AND MAP_CLM.CLM_SECT <> '$NOOID'
              ) MAP_CLM
              INNER JOIN ( SELECT   MAP_POLICY_CLAIM.BE_ID AS BE_ID
                                  , MAP_POLICY_CLAIM.PLCY_NBR AS PLCY_NBR
								  , MAP_POLICY_CLAIM.PLCY_PROD_DEPT_NAME 
								  , MAP_POLICY_CLAIM.PLCY_LOB_NAME
                                  , MAP_POLICY_CLAIM.PROD_DEPT_NAME AS PROD_DEPT_NAME
                           FROM     ( SELECT    MAP_POLICY_CLAIM.BE_ID
                                              , MAP_POLICY_CLAIM.START_DATE
                                              , MAP_POLICY_CLAIM.END_DATE
                                              , MAP_POLICY_CLAIM.UL
                                              , MAP_POLICY_CLAIM.BRCH_GRP
                                              , MAP_POLICY_CLAIM.BRCH_GRP_NAME
                                              , MAP_POLICY_CLAIM.BRCHGRP_CD
                                              , MAP_POLICY_CLAIM.HIGHLVL_BRKRGRP
                                              , MAP_POLICY_CLAIM.HIGHLVL_BRKRGRP_NAME
                                              , MAP_POLICY_CLAIM.HIGHLVL_BRKRGRP_CD
                                              , MAP_POLICY_CLAIM.SKELETON_RISK_FLG
                                              , MAP_POLICY_CLAIM.SKELETON_RISK_FLG_NAME
                                              , MAP_POLICY_CLAIM.SKELETON_RISK_FLG_CD
                                              , MAP_POLICY_CLAIM.AUTHORIZED_FLG
                                              , MAP_POLICY_CLAIM.AUTHORIZED_FLG_NAME
                                              , MAP_POLICY_CLAIM.AUTHORIZED_FLG_CD
                                              , MAP_POLICY_CLAIM.MASTERCLASS1
                                              , MAP_POLICY_CLAIM.MASTERCLASS1_NAME
                                              , MAP_POLICY_CLAIM.MASTERCLASS1_CD
                                              , MAP_POLICY_CLAIM.RENEW_BUS
                                              , MAP_POLICY_CLAIM.RENEW_BUS_NAME
                                              , MAP_POLICY_CLAIM.RENEW_BUS_CD
                                              , MAP_POLICY_CLAIM.ASSMD_DIRECT
                                              , MAP_POLICY_CLAIM.ASSMD_DIRECT_NAME
                                              , MAP_POLICY_CLAIM.ASSMD_DIRECT_CD
                                              , MAP_POLICY_CLAIM.RISK_LOC_REG
                                              , MAP_POLICY_CLAIM.RISK_LOC_REG_NAME
                                              , MAP_POLICY_CLAIM.RISK_LOC_REG_CD
                                              , MAP_POLICY_CLAIM.RISK_LOC_CTRY
                                              , MAP_POLICY_CLAIM.RISK_LOC_CTRY_NAME
                                              , MAP_POLICY_CLAIM.RISK_LOC_CTRY_CD
                                              , MAP_POLICY_CLAIM.RISK_LOC_ST
                                              , MAP_POLICY_CLAIM.RISK_LOC_ST_NAME
                                              , MAP_POLICY_CLAIM.RISK_LOC_ST_CD
                                              , MAP_POLICY_CLAIM.GEO_CLASS
                                              , MAP_POLICY_CLAIM.GEO_CLASS_NAME
                                              , MAP_POLICY_CLAIM.GEO_CLASS_CD
                                              , MAP_POLICY_CLAIM.CONST
                                              , MAP_POLICY_CLAIM.CONST_NAME
                                              , MAP_POLICY_CLAIM.CONST_CD
                                              , MAP_POLICY_CLAIM.PLCY_INTRNL_STAT
                                              , MAP_POLICY_CLAIM.PLCY_INTRNL_STAT_NAME
                                              , MAP_POLICY_CLAIM.PLCY_INTRNL_STAT_CD
                                              , MAP_POLICY_CLAIM.PLCY_COV_TYPE
                                              , MAP_POLICY_CLAIM.PLCY_COV_TYPE_NAME
                                              , MAP_POLICY_CLAIM.PLCY_COV_TYPE_CD
                                              , MAP_POLICY_CLAIM.INWD_OTWD
                                              , MAP_POLICY_CLAIM.INWD_OTWD_NAME
                                              , MAP_POLICY_CLAIM.INWD_OTWD_CD
                                              , MAP_POLICY_CLAIM.PLCY_TYPE
                                              , MAP_POLICY_CLAIM.PLCY_TYPE_NAME
                                              , MAP_POLICY_CLAIM.PLCY_TYPE_CD
                                              , MAP_POLICY_CLAIM.NEW_RENEW
                                              , MAP_POLICY_CLAIM.NEW_RENEW_NAME
                                              , MAP_POLICY_CLAIM.NEW_RENEW_CD
                                              , MAP_POLICY_CLAIM.PLCY_FORM
                                              , MAP_POLICY_CLAIM.PLCY_FORM_NAME
                                              , MAP_POLICY_CLAIM.PLCY_FORM_CD
                                              , MAP_POLICY_CLAIM.PLCY_TERM
                                              , MAP_POLICY_CLAIM.PLCY_TERM_NAME
                                              , MAP_POLICY_CLAIM.PLCY_TERM_CD
                                              , MAP_POLICY_CLAIM.PROD
                                              , MAP_POLICY_CLAIM.PROD_NAME
                                              , MAP_POLICY_CLAIM.PROD_CD
                                              , MAP_POLICY_CLAIM.CANC_TERM
                                              , MAP_POLICY_CLAIM.CANC_TERM_NAME
                                              , MAP_POLICY_CLAIM.CANC_TERM_CD
                                              , MAP_POLICY_CLAIM.REASON
                                              , MAP_POLICY_CLAIM.REASON_NAME
                                              , MAP_POLICY_CLAIM.REASON_CD
                                              , MAP_POLICY_CLAIM.INST_FREQ
                                              , MAP_POLICY_CLAIM.INST_FREQ_NAME
                                              , MAP_POLICY_CLAIM.INST_FREQ_CD
                                              , MAP_POLICY_CLAIM.PLCY_STAT
                                              , MAP_POLICY_CLAIM.PLCY_STAT_NAME
                                              , MAP_POLICY_CLAIM.PLCY_STAT_CD
                                              , MAP_POLICY_CLAIM.PLCY_REC_TYPE
                                              , MAP_POLICY_CLAIM.PLCY_REC_TYPE_NAME
                                              , MAP_POLICY_CLAIM.PLCY_REC_TYPE_CD
                                              , MAP_POLICY_CLAIM.CTRY_OF_ORIG
                                              , MAP_POLICY_CLAIM.CTRY_OF_ORIG_NAME
                                              , MAP_POLICY_CLAIM.CTRY_OF_ORIG_CD
                                              , MAP_POLICY_CLAIM.NBR_OF_INST
                                              , MAP_POLICY_CLAIM.NBR_OF_INST_NAME
                                              , MAP_POLICY_CLAIM.NBR_OF_INST_CD
                                              , MAP_POLICY_CLAIM.LOB
                                              , MAP_POLICY_CLAIM.LOB_NAME
                                              , MAP_POLICY_CLAIM.LOB_CD
                                              , MAP_POLICY_CLAIM.PUC
                                              , MAP_POLICY_CLAIM.PUC_NAME
                                              , MAP_POLICY_CLAIM.PUC_CD
                                              , MAP_POLICY_CLAIM.PROD_GRP
                                              , MAP_POLICY_CLAIM.PROD_GRP_NAME
                                              , MAP_POLICY_CLAIM.PROD_GRP_CD
                                              , MAP_POLICY_CLAIM.UW
                                              , MAP_POLICY_CLAIM.UW_NAME
                                              , MAP_POLICY_CLAIM.UW_FIRST_NM
                                              , MAP_POLICY_CLAIM.UW_LAST_NM
                                              , MAP_POLICY_CLAIM.UW_CD
                                              , MAP_POLICY_CLAIM.U_A
                                              , MAP_POLICY_CLAIM.U_A_NAME
                                              , MAP_POLICY_CLAIM.U_A_FIRST_NM
                                              , MAP_POLICY_CLAIM.U_A_LAST_NM
                                              , MAP_POLICY_CLAIM.U_A_CD
                                              , MAP_POLICY_CLAIM.INSRD
                                              , MAP_POLICY_CLAIM.INSRD_NAME
                                              , MAP_POLICY_CLAIM.INSRD_REG
                                              , MAP_POLICY_CLAIM.INSRD_CTRY
                                              , MAP_POLICY_CLAIM.INSRD_ST
                                              , MAP_POLICY_CLAIM.INSRD_NAIC
                                              , MAP_POLICY_CLAIM.INSRD_LEGAL_NM
                                              , MAP_POLICY_CLAIM.INSRD_ADDR_NM
                                              , MAP_POLICY_CLAIM.INSRD_ADDR
                                              , MAP_POLICY_CLAIM.INSRED_POSTAL_CD
                                              , MAP_POLICY_CLAIM.INSRD_FORTUNE_500
                                              , MAP_POLICY_CLAIM.INSRD_MKT_CAP
                                              , MAP_POLICY_CLAIM.INSRD_ANN_REV
                                              , MAP_POLICY_CLAIM.INSRD_D_AND_B
                                              , MAP_POLICY_CLAIM.INSRD_PHONE_NBR
                                              , MAP_POLICY_CLAIM.INSRD_FAX_NBR
                                              , MAP_POLICY_CLAIM.INSRD_CD
                                              , MAP_POLICY_CLAIM.ASSRD
                                              , MAP_POLICY_CLAIM.ASSRD_NAME
                                              , MAP_POLICY_CLAIM.ASSRD_ADDR_1
                                              , MAP_POLICY_CLAIM.ASSRD_ADDR_2
                                              , MAP_POLICY_CLAIM.ASSRD_ADDR_3
                                              , MAP_POLICY_CLAIM.ASSRD_ADDR_4
                                              , MAP_POLICY_CLAIM.ASSRD_ADDR_5
                                              , MAP_POLICY_CLAIM.ASSRD_REG
                                              , MAP_POLICY_CLAIM.ASSRD_CTRY
                                              , MAP_POLICY_CLAIM.ASSRD_ST
                                              , MAP_POLICY_CLAIM.ASSRD_NAIC
                                              , MAP_POLICY_CLAIM.ASSRD_LEGAL_NM
                                              , MAP_POLICY_CLAIM.ASSRD_ADDR_NM
                                              , MAP_POLICY_CLAIM.ASSRD_ADDR
                                              , MAP_POLICY_CLAIM.ASSRD_POSTAL_CD
                                              , MAP_POLICY_CLAIM.ASSRD_FORTUNE_500
                                              , MAP_POLICY_CLAIM.ASSRD_MKT_CAP
                                              , MAP_POLICY_CLAIM.ASSRD_ANN_REV
                                              , MAP_POLICY_CLAIM.ASSRD_D_AND_B
                                              , MAP_POLICY_CLAIM.ASSRD_PHONE_NBR
                                              , MAP_POLICY_CLAIM.ASSRD_NFP_FLG
                                              , MAP_POLICY_CLAIM.ASSRD_FAX_NBR
                                              , MAP_POLICY_CLAIM.ASSRD_CD
                                              , MAP_POLICY_CLAIM.ASSR_RPII_FLG
                                              , MAP_POLICY_CLAIM.ASSURED_TOTAL_REVENUE
                                              , MAP_POLICY_CLAIM.ASSURED_GENERAL_2
                                              , MAP_POLICY_CLAIM.ASSURED_GENERAL_1
                                              , MAP_POLICY_CLAIM.REASSRD
                                              , MAP_POLICY_CLAIM.REASSRD_NAME
                                              , MAP_POLICY_CLAIM.REASSRD_REG
                                              , MAP_POLICY_CLAIM.REASSRD_CTRY
                                              , MAP_POLICY_CLAIM.REASSRD_ST
                                              , MAP_POLICY_CLAIM.REASSRD_NAIC
                                              , MAP_POLICY_CLAIM.REASSRD_LEGAL_NM
                                              , MAP_POLICY_CLAIM.REASSRD_ADDR_NM
                                              , MAP_POLICY_CLAIM.REASSRD_ADDR
                                              , MAP_POLICY_CLAIM.REASSRD_POSTAL_CD
                                              , MAP_POLICY_CLAIM.REASSRD_FORTUNE_500
                                              , MAP_POLICY_CLAIM.REASSRD_MKT_CAP
                                              , MAP_POLICY_CLAIM.REASSRD_ANN_REV
                                              , MAP_POLICY_CLAIM.REASSRD_D_AND_B
                                              , MAP_POLICY_CLAIM.REASSRD_PHONE_NBR
                                              , MAP_POLICY_CLAIM.REASSRD_FAX_NBR
                                              , MAP_POLICY_CLAIM.REASSRD_NFP_FLG
                                              , MAP_POLICY_CLAIM.REASSRD_CODE
                                              , MAP_POLICY_CLAIM.REASSURED_RPII_FLAG
                                              , MAP_POLICY_CLAIM.REASSURED_GENERAL_1
                                              , MAP_POLICY_CLAIM.REASSURED_GENERAL_2
                                              , MAP_POLICY_CLAIM.REASSURED_TOTAL_REVENUE
                                              , MAP_POLICY_CLAIM.RSC
                                              , MAP_POLICY_CLAIM.RSC_NAME
                                              , MAP_POLICY_CLAIM.RSC_REG
                                              , MAP_POLICY_CLAIM.RSC_OTRY
                                              , MAP_POLICY_CLAIM.RSC_ST
                                              , MAP_POLICY_CLAIM.RSC_NAIC
                                              , MAP_POLICY_CLAIM.RSC_LEGAL_NM
                                              , MAP_POLICY_CLAIM.RSC_ADDR_NM
                                              , MAP_POLICY_CLAIM.RSC_ADDR
                                              , MAP_POLICY_CLAIM.RSC_POSTAL_CD
                                              , MAP_POLICY_CLAIM.RSC__FORTUNE_500
                                              , MAP_POLICY_CLAIM.RSC_MKT_CAP
                                              , MAP_POLICY_CLAIM.RSC_ANN_REV
                                              , MAP_POLICY_CLAIM.RSC_D_AND_B
                                              , MAP_POLICY_CLAIM.RSC_PHONE_NBR
                                              , MAP_POLICY_CLAIM.RSC_FAX_NBR
                                              , MAP_POLICY_CLAIM.RSC_CD
                                              , MAP_POLICY_CLAIM.ORIG_BRKR
                                              , MAP_POLICY_CLAIM.ORIG_BRKR_NAME
                                              , MAP_POLICY_CLAIM.ORIG_BRKR_ADDR_1
                                              , MAP_POLICY_CLAIM.ORIG_BRKR_ADDR_2
                                              , MAP_POLICY_CLAIM.ORIG_BRKR_CITY
                                              , MAP_POLICY_CLAIM.ORIG_BRKR_POSTAL_CD
                                              , MAP_POLICY_CLAIM.ORIG_BRKR_CTRY
                                              , MAP_POLICY_CLAIM.ORIG_BRKR_PHONE_NBR
                                              , MAP_POLICY_CLAIM.ORIG_BRKR_FAX_NBR
                                              , MAP_POLICY_CLAIM.ORIG_BRKR_CD
                                              , MAP_POLICY_CLAIM.CAPTIVE
                                              , MAP_POLICY_CLAIM.CAPTIVE_NAME
                                              , MAP_POLICY_CLAIM.CAPTIVE_STREET_1
                                              , MAP_POLICY_CLAIM.CAPTIVE_STREET_2
                                              , MAP_POLICY_CLAIM.CAPTIVE_CITY
                                              , MAP_POLICY_CLAIM.CAPTIVE_ST
                                              , MAP_POLICY_CLAIM.CAPTIVE_POSTAL_CD
                                              , MAP_POLICY_CLAIM.CAPTIVE_CTRY
                                              , MAP_POLICY_CLAIM.CAPTIVE_CD
                                              , MAP_POLICY_CLAIM.BRKR_CONT
                                              , MAP_POLICY_CLAIM.BRKR_CONT_NAME
                                              , MAP_POLICY_CLAIM.BRKR_CONT_COMP_CD
                                              , MAP_POLICY_CLAIM.BRKR_CONT_COMP_NM
                                              , MAP_POLICY_CLAIM.BRKR_CONT_CD
                                              , MAP_POLICY_CLAIM.ORIG_BRKR_CONT_CD
                                              , MAP_POLICY_CLAIM.MSTR_PLCY
                                              , MAP_POLICY_CLAIM.MSTR_PLCY_NAME
                                              , MAP_POLICY_CLAIM.MSTR_PLCY_CD
                                              , MAP_POLICY_CLAIM.MSTR_PLCY_TYPE
                                              , MAP_POLICY_CLAIM.MSTR_PLCY_MTYPES
                                              , MAP_POLICY_CLAIM.MSTR_PLCY_1
                                              , MAP_POLICY_CLAIM.MSTR_PLCY_NAME_1
                                              , MAP_POLICY_CLAIM.MSTR_PLCY_CD_1
                                              , MAP_POLICY_CLAIM.MSTR_PLCY_TYPE_1
                                              , MAP_POLICY_CLAIM.MSTR_PLCY_MTYPES_1
                                              , MAP_POLICY_CLAIM.MSTR_PLCY_2
                                              , MAP_POLICY_CLAIM.MSTR_PLCY_NAME_2
                                              , MAP_POLICY_CLAIM.MSTR_PLCY_CD_2
                                              , MAP_POLICY_CLAIM.MSTR_PLCY_TYPE_2
                                              , MAP_POLICY_CLAIM.MSTR_PLCY_MTYPES_2
                                              , MAP_POLICY_CLAIM.MSTR_PLCY_3
                                              , MAP_POLICY_CLAIM.MSTR_PLCY_NAME_3
                                              , MAP_POLICY_CLAIM.MSTR_PLCY_CD_3
                                              , MAP_POLICY_CLAIM.MSTR_PLCY_TYPE_3
                                              , MAP_POLICY_CLAIM.MSTR_PLCY_MTYPES_3
                                              , MAP_POLICY_CLAIM.PLCY_SECT_DET
                                              , MAP_POLICY_CLAIM.PLCY
                                              , MAP_POLICY_CLAIM.PLCY_NAME
                                              , MAP_POLICY_CLAIM.PLCY_ENDRSMNT_NUM
                                              , MAP_POLICY_CLAIM.PLCY_NBR
                                              , MAP_POLICY_CLAIM.PLCY_RENEW_OF
                                              , MAP_POLICY_CLAIM.LAST_UPDT_DT
                                              , MAP_POLICY_CLAIM.AWAC_PCT_SHARE
                                              , MAP_POLICY_CLAIM.COMM_P_1
                                              , MAP_POLICY_CLAIM.INCEPT__1
                                              , MAP_POLICY_CLAIM.EXP__1
                                              , MAP_POLICY_CLAIM.WRTTN_DT
                                              , MAP_POLICY_CLAIM.RECVD_DT
                                              , MAP_POLICY_CLAIM.BOUND_DT
                                              , MAP_POLICY_CLAIM.QUOTE_DT
                                              , MAP_POLICY_CLAIM.PENDLIT_DT
                                              , MAP_POLICY_CLAIM.PLCY_CD
                                              , MAP_POLICY_CLAIM.UW__1
                                              , MAP_POLICY_CLAIM.PLCY_ADMITTED_FLAG
                                              , MAP_POLICY_CLAIM.PLCY_SECT
                                              , MAP_POLICY_CLAIM.PLCY_SECT_NAME
                                              , MAP_POLICY_CLAIM.SECT_STAT
                                              , MAP_POLICY_CLAIM.SECT_TYPE
                                              , MAP_POLICY_CLAIM.PLCY_SECT_CD
                                              , MAP_POLICY_CLAIM.COV
                                              , MAP_POLICY_CLAIM.BRKRGRP
                                              , MAP_POLICY_CLAIM.BRKRGRP_NAME
                                              , MAP_POLICY_CLAIM.BRKRGRP_CD
                                              , MAP_POLICY_CLAIM.BRANCH
                                              , MAP_POLICY_CLAIM.BRANCH_NAME
                                              , MAP_POLICY_CLAIM.BRANCH_CD
                                              , MAP_POLICY_CLAIM.PROD_DEPT
                                              , MAP_POLICY_CLAIM.PROD_DEPT_NAME
                                              , MAP_POLICY_CLAIM.PROD_DEPT_CD
                                              , MAP_POLICY_CLAIM.ASLOB
                                              , MAP_POLICY_CLAIM.ASLOB_NAME
                                              , MAP_POLICY_CLAIM.ASLOB_CODE
                                              , MAP_POLICY_CLAIM.NYFTZ
                                              , MAP_POLICY_CLAIM.BRKR
                                              , MAP_POLICY_CLAIM.BRKR_NAME
                                              , MAP_POLICY_CLAIM.BRKR_ADDR_LN_5
                                              , MAP_POLICY_CLAIM.BRKR_ADDR_LN_1
                                              , MAP_POLICY_CLAIM.BRKR_RPII_FLG
                                              , MAP_POLICY_CLAIM.BRKR_ADDR_LN_2
                                              , MAP_POLICY_CLAIM.BRKR_ADDR_LN_3
                                              , MAP_POLICY_CLAIM.BRKR_ADDR_LN_4
                                              , MAP_POLICY_CLAIM.BRKR_REG
                                              , MAP_POLICY_CLAIM.BRKR_CTRY
                                              , MAP_POLICY_CLAIM.BRKR_LEGAL_NM
                                              , MAP_POLICY_CLAIM.BRKR_ADDR
                                              , MAP_POLICY_CLAIM.BRKR_POSTAL_CD
                                              , MAP_POLICY_CLAIM.BRKR_PHONE_NBR
                                              , MAP_POLICY_CLAIM.BRKR_FAX_NBR
                                              , MAP_POLICY_CLAIM.BRKR_FORTUNE_500
                                              , MAP_POLICY_CLAIM.BRKR_MKT_CAP
                                              , MAP_POLICY_CLAIM.BRKR_ANN_REV
                                              , MAP_POLICY_CLAIM.BRKR_D_AND_B
                                              , MAP_POLICY_CLAIM.BRKR_ST
                                              , MAP_POLICY_CLAIM.BRKR_ADDR_NM
                                              , MAP_POLICY_CLAIM.BRKR_CD
                                              , MAP_POLICY_CLAIM.BRKR_NAIC
                                              , MAP_POLICY_CLAIM.BROKER_GENERAL_1
                                              , MAP_POLICY_CLAIM.BROKER_GENERAL_2
                                              , MAP_POLICY_CLAIM.BROKER_TOTAL_REVENUE
                                              , MAP_POLICY_CLAIM.SECT
                                              , MAP_POLICY_CLAIM.SECT_NAME
                                              , MAP_POLICY_CLAIM.SECT_CD
                                              , MAP_POLICY_CLAIM.WRDNG
                                              , MAP_POLICY_CLAIM.LOSSADJUSTER
                                              , MAP_POLICY_CLAIM.SUBJ
                                              , MAP_POLICY_CLAIM.PLCY_LOB
                                              , MAP_POLICY_CLAIM.PLCY_LOB_NAME
                                              , MAP_POLICY_CLAIM.PLCY_LOB_CD
                                              , MAP_POLICY_CLAIM.PLCY_PUC
                                              , MAP_POLICY_CLAIM.PLCY_PUC_NAME
                                              , MAP_POLICY_CLAIM.PLCY_PUC_CD
                                              , MAP_POLICY_CLAIM.PLCY_PROD_GRP
                                              , MAP_POLICY_CLAIM.PLCY_PROD_GRP_NAME
                                              , MAP_POLICY_CLAIM.PLCY_PROD_GRP_CD
                                              , MAP_POLICY_CLAIM.PLCY_PROD_DEPT
                                              , MAP_POLICY_CLAIM.PLCY_PROD_DEPT_NAME
                                              , MAP_POLICY_CLAIM.PLCY_PROD_DEPT_CD
                                              , MAP_POLICY_CLAIM.PLCY_PROD_SECT
                                              , MAP_POLICY_CLAIM.PLCY_PROD_SECT_NAME
                                              , MAP_POLICY_CLAIM.PLCY_PROD_SECT_CD
                                              , MAP_POLICY_CLAIM.RISK_LOC_CTRY_PARENT
                                              , MAP_POLICY_CLAIM.RISK_LOC_ST_PARENT
                                              , MAP_POLICY_CLAIM.RISK_LOC_REG_PARENT
                                              , MAP_POLICY_CLAIM.BROKER_EMAIL
                                              , MAP_POLICY_CLAIM.ASSRD_TICKER
                                      FROM      ( SELECT    EDW_PREPROD.dbo.MAP_POLICY_DIRECT.BE_ID
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.START_DATE
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.END_DATE
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.UL
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.BRCH_GRP
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.BRCH_GRP_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.BRCHGRP_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.HIGHLVL_BRKRGRP
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.HIGHLVL_BRKRGRP_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.HIGHLVL_BRKRGRP_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.SKELETON_RISK_FLG
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.SKELETON_RISK_FLG_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.SKELETON_RISK_FLG_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.AUTHORIZED_FLG
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.AUTHORIZED_FLG_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.AUTHORIZED_FLG_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.MASTERCLASS1
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.MASTERCLASS1_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.MASTERCLASS1_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.RENEW_BUS
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.RENEW_BUS_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.RENEW_BUS_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.ASSMD_DIRECT
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.ASSMD_DIRECT_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.ASSMD_DIRECT_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.RISK_LOC_REG
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.RISK_LOC_REG_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.RISK_LOC_REG_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.RISK_LOC_CTRY
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.RISK_LOC_CTRY_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.RISK_LOC_CTRY_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.RISK_LOC_ST
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.RISK_LOC_ST_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.RISK_LOC_ST_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.GEO_CLASS
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.GEO_CLASS_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.GEO_CLASS_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.CONST
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.CONST_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.CONST_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.PLCY_INTRNL_STAT
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.PLCY_INTRNL_STAT_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.PLCY_INTRNL_STAT_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.PLCY_COV_TYPE
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.PLCY_COV_TYPE_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.PLCY_COV_TYPE_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.INWD_OTWD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.INWD_OTWD_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.INWD_OTWD_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.PLCY_TYPE
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.PLCY_TYPE_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.PLCY_TYPE_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.NEW_RENEW
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.NEW_RENEW_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.NEW_RENEW_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.PLCY_FORM
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.PLCY_FORM_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.PLCY_FORM_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.PLCY_TERM
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.PLCY_TERM_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.PLCY_TERM_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.PROD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.PROD_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.PROD_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.CANC_TERM
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.CANC_TERM_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.CANC_TERM_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.REASON
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.REASON_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.REASON_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.INST_FREQ
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.INST_FREQ_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.INST_FREQ_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.PLCY_STAT
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.PLCY_STAT_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.PLCY_STAT_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.PLCY_REC_TYPE
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.PLCY_REC_TYPE_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.PLCY_REC_TYPE_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.CTRY_OF_ORIG
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.CTRY_OF_ORIG_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.CTRY_OF_ORIG_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.NBR_OF_INST
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.NBR_OF_INST_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.NBR_OF_INST_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.LOB
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.LOB_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.LOB_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.PUC
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.PUC_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.PUC_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.PROD_GRP
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.PROD_GRP_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.PROD_GRP_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.UW
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.UW_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.UW_FIRST_NM
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.UW_LAST_NM
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.UW_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.U_A
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.U_A_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.U_A_FIRST_NM
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.U_A_LAST_NM
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.U_A_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.INSRD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.INSRD_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.INSRD_REG
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.INSRD_CTRY
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.INSRD_ST
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.INSRD_NAIC
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.INSRD_LEGAL_NM
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.INSRD_ADDR_NM
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.INSRD_ADDR
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.INSRED_POSTAL_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.INSRD_FORTUNE_500
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.INSRD_MKT_CAP
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.INSRD_ANN_REV
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.INSRD_D_AND_B
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.INSRD_PHONE_NBR
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.INSRD_FAX_NBR
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.INSRD_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.ASSRD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.ASSRD_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.ASSRD_ADDR_1
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.ASSRD_ADDR_2
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.ASSRD_ADDR_3
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.ASSRD_ADDR_4
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.ASSRD_ADDR_5
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.ASSRD_REG
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.ASSRD_CTRY
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.ASSRD_ST
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.ASSRD_NAIC
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.ASSRD_LEGAL_NM
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.ASSRD_ADDR_NM
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.ASSRD_ADDR
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.ASSRD_POSTAL_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.ASSRD_FORTUNE_500
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.ASSRD_MKT_CAP
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.ASSRD_ANN_REV
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.ASSRD_D_AND_B
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.ASSRD_PHONE_NBR
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.ASSRD_NFP_FLG
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.ASSRD_FAX_NBR
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.ASSRD_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.ASSR_RPII_FLG
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.ASSURED_TOTAL_REVENUE
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.ASSURED_GENERAL_2
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.ASSURED_GENERAL_1
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.REASSRD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.REASSRD_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.REASSRD_REG
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.REASSRD_CTRY
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.REASSRD_ST
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.REASSRD_NAIC
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.REASSRD_LEGAL_NM
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.REASSRD_ADDR_NM
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.REASSRD_ADDR
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.REASSRD_POSTAL_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.REASSRD_FORTUNE_500
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.REASSRD_MKT_CAP
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.REASSRD_ANN_REV
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.REASSRD_D_AND_B
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.REASSRD_PHONE_NBR
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.REASSRD_FAX_NBR
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.REASSRD_NFP_FLG
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.REASSRD_CODE
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.REASSURED_RPII_FLAG
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.REASSURED_GENERAL_1
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.REASSURED_GENERAL_2
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.REASSURED_TOTAL_REVENUE
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.RSC
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.RSC_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.RSC_REG
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.RSC_OTRY
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.RSC_ST
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.RSC_NAIC
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.RSC_LEGAL_NM
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.RSC_ADDR_NM
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.RSC_ADDR
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.RSC_POSTAL_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.RSC__FORTUNE_500
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.RSC_MKT_CAP
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.RSC_ANN_REV
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.RSC_D_AND_B
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.RSC_PHONE_NBR
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.RSC_FAX_NBR
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.RSC_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.ORIG_BRKR
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.ORIG_BRKR_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.ORIG_BRKR_ADDR_1
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.ORIG_BRKR_ADDR_2
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.ORIG_BRKR_CITY
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.ORIG_BRKR_POSTAL_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.ORIG_BRKR_CTRY
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.ORIG_BRKR_PHONE_NBR
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.ORIG_BRKR_FAX_NBR
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.ORIG_BRKR_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.CAPTIVE
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.CAPTIVE_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.CAPTIVE_STREET_1
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.CAPTIVE_STREET_2
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.CAPTIVE_CITY
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.CAPTIVE_ST
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.CAPTIVE_POSTAL_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.CAPTIVE_CTRY
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.CAPTIVE_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.BRKR_CONT
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.BRKR_CONT_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.BRKR_CONT_COMP_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.BRKR_CONT_COMP_NM
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.BRKR_CONT_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.ORIG_BRKR_CONT_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.MSTR_PLCY
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.MSTR_PLCY_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.MSTR_PLCY_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.MSTR_PLCY_TYPE
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.MSTR_PLCY_MTYPES
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.MSTR_PLCY_1
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.MSTR_PLCY_NAME_1
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.MSTR_PLCY_CD_1
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.MSTR_PLCY_TYPE_1
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.MSTR_PLCY_MTYPES_1
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.MSTR_PLCY_2
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.MSTR_PLCY_NAME_2
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.MSTR_PLCY_CD_2
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.MSTR_PLCY_TYPE_2
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.MSTR_PLCY_MTYPES_2
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.MSTR_PLCY_3
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.MSTR_PLCY_NAME_3
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.MSTR_PLCY_CD_3
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.MSTR_PLCY_TYPE_3
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.MSTR_PLCY_MTYPES_3
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.PLCY_SECT_DET
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.PLCY
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.PLCY_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.PLCY_ENDRSMNT_NUM
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.PLCY_NBR
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.PLCY_RENEW_OF
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.LAST_UPDT_DT
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.AWAC_PCT_SHARE
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.COMM_P_1
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.INCEPT__1
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.EXP__1
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.WRTTN_DT
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.RECVD_DT
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.BOUND_DT
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.QUOTE_DT
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.PENDLIT_DT
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.PLCY_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.UW__1
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.PLCY_ADMITTED_FLAG
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.PLCY_SECT
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.PLCY_SECT_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.SECT_STAT
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.SECT_TYPE
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.PLCY_SECT_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.COV
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.BRKRGRP
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.BRKRGRP_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.BRKRGRP_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.BRANCH
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.BRANCH_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.BRANCH_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.PROD_DEPT
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.PROD_DEPT_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.PROD_DEPT_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.ASLOB
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.ASLOB_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.ASLOB_CODE
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.NYFTZ
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.BRKR
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.BRKR_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.BRKR_ADDR_LN_5
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.BRKR_ADDR_LN_1
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.BRKR_RPII_FLG
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.BRKR_ADDR_LN_2
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.BRKR_ADDR_LN_3
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.BRKR_ADDR_LN_4
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.BRKR_REG
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.BRKR_CTRY
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.BRKR_LEGAL_NM
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.BRKR_ADDR
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.BRKR_POSTAL_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.BRKR_PHONE_NBR
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.BRKR_FAX_NBR
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.BRKR_FORTUNE_500
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.BRKR_MKT_CAP
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.BRKR_ANN_REV
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.BRKR_D_AND_B
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.BRKR_ST
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.BRKR_ADDR_NM
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.BRKR_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.BRKR_NAIC
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.BROKER_GENERAL_1
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.BROKER_GENERAL_2
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.BROKER_TOTAL_REVENUE
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.SECT
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.SECT_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.SECT_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.WRDNG
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.LOSSADJUSTER
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.SUBJ
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.PLCY_LOB
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.PLCY_LOB_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.PLCY_LOB_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.PLCY_PUC
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.PLCY_PUC_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.PLCY_PUC_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.PLCY_PROD_GRP
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.PLCY_PROD_GRP_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.PLCY_PROD_GRP_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.PLCY_PROD_DEPT
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.PLCY_PROD_DEPT_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.PLCY_PROD_DEPT_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.PLCY_PROD_SECT
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.PLCY_PROD_SECT_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.PLCY_PROD_SECT_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.RISK_LOC_CTRY_PARENT
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.RISK_LOC_ST_PARENT
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.RISK_LOC_REG_PARENT
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.BROKER_EMAIL
                                                          , EDW_PREPROD.dbo.MAP_POLICY_DIRECT.ASSRD_TICKER
                                                  FROM      EDW_PREPROD.dbo.MAP_POLICY_DIRECT
                                                  UNION
                                                  SELECT    EDW_PREPROD.dbo.MAP_POLICY_RI.BE_ID
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.START_DATE
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.END_DATE
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.UL
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.BRCH_GRP
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.BRCH_GRP_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.BRCHGRP_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.HIGHLVL_BRKRGRP
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.HIGHLVL_BRKRGRP_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.HIGHLVL_BRKRGRP_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.SKELETON_RISK_FLG
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.SKELETON_RISK_FLG_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.SKELETON_RISK_FLG_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.AUTHORIZED_FLG
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.AUTHORIZED_FLG_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.AUTHORIZED_FLG_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.MASTERCLASS1
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.MASTERCLASS1_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.MASTERCLASS1_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.RENEW_BUS
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.RENEW_BUS_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.RENEW_BUS_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.ASSMD_DIRECT
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.ASSMD_DIRECT_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.ASSMD_DIRECT_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.RISK_LOC_REG
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.RISK_LOC_REG_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.RISK_LOC_REG_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.RISK_LOC_CTRY
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.RISK_LOC_CTRY_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.RISK_LOC_CTRY_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.RISK_LOC_ST
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.RISK_LOC_ST_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.RISK_LOC_ST_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.GEO_CLASS
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.GEO_CLASS_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.GEO_CLASS_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.CONST
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.CONST_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.CONST_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.PLCY_INTRNL_STAT
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.PLCY_INTRNL_STAT_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.PLCY_INTRNL_STAT_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.PLCY_COV_TYPE
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.PLCY_COV_TYPE_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.PLCY_COV_TYPE_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.INWD_OTWD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.INWD_OTWD_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.INWD_OTWD_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.PLCY_TYPE
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.PLCY_TYPE_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.PLCY_TYPE_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.NEW_RENEW
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.NEW_RENEW_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.NEW_RENEW_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.PLCY_FORM
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.PLCY_FORM_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.PLCY_FORM_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.PLCY_TERM
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.PLCY_TERM_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.PLCY_TERM_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.PROD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.PROD_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.PROD_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.CANC_TERM
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.CANC_TERM_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.CANC_TERM_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.REASON
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.REASON_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.REASON_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.INST_FREQ
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.INST_FREQ_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.INST_FREQ_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.PLCY_STAT
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.PLCY_STAT_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.PLCY_STAT_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.PLCY_REC_TYPE
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.PLCY_REC_TYPE_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.PLCY_REC_TYPE_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.CTRY_OF_ORIG
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.CTRY_OF_ORIG_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.CTRY_OF_ORIG_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.NBR_OF_INST
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.NBR_OF_INST_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.NBR_OF_INST_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.LOB
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.LOB_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.LOB_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.PUC
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.PUC_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.PUC_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.PROD_GRP
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.PROD_GRP_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.PROD_GRP_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.UW
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.UW_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.UW_FIRST_NM
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.UW_LAST_NM
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.UW_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.U_A
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.U_A_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.U_A_FIRST_NM
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.U_A_LAST_NM
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.U_A_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.INSRD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.INSRD_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.INSRD_REG
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.INSRD_CTRY
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.INSRD_ST
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.INSRD_NAIC
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.INSRD_LEGAL_NM
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.INSRD_ADDR_NM
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.INSRD_ADDR
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.INSRED_POSTAL_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.INSRD_FORTUNE_500
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.INSRD_MKT_CAP
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.INSRD_ANN_REV
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.INSRD_D_AND_B
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.INSRD_PHONE_NBR
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.INSRD_FAX_NBR
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.INSRD_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.ASSRD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.ASSRD_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.ASSRD_ADDR_1
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.ASSRD_ADDR_2
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.ASSRD_ADDR_3
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.ASSRD_ADDR_4
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.ASSRD_ADDR_5
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.ASSRD_REG
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.ASSRD_CTRY
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.ASSRD_ST
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.ASSRD_NAIC
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.ASSRD_LEGAL_NM
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.ASSRD_ADDR_NM
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.ASSRD_ADDR
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.ASSRD_POSTAL_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.ASSRD_FORTUNE_500
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.ASSRD_MKT_CAP
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.ASSRD_ANN_REV
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.ASSRD_D_AND_B
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.ASSRD_PHONE_NBR
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.ASSRD_NFP_FLG
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.ASSRD_FAX_NBR
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.ASSRD_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.ASSR_RPII_FLG
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.ASSURED_TOTAL_REVENUE
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.ASSURED_GENERAL_2
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.ASSURED_GENERAL_1
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.REASSRD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.REASSRD_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.REASSRD_REG
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.REASSRD_CTRY
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.REASSRD_ST
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.REASSRD_NAIC
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.REASSRD_LEGAL_NM
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.REASSRD_ADDR_NM
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.REASSRD_ADDR
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.REASSRD_POSTAL_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.REASSRD_FORTUNE_500
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.REASSRD_MKT_CAP
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.REASSRD_ANN_REV
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.REASSRD_D_AND_B
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.REASSRD_PHONE_NBR
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.REASSRD_FAX_NBR
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.REASSRD_NFP_FLG
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.REASSRD_CODE
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.REASSURED_RPII_FLAG
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.REASSURED_GENERAL_1
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.REASSURED_GENERAL_2
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.REASSURED_TOTAL_REVENUE
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.RSC
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.RSC_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.RSC_REG
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.RSC_OTRY
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.RSC_ST
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.RSC_NAIC
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.RSC_LEGAL_NM
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.RSC_ADDR_NM
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.RSC_ADDR
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.RSC_POSTAL_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.RSC__FORTUNE_500
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.RSC_MKT_CAP
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.RSC_ANN_REV
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.RSC_D_AND_B
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.RSC_PHONE_NBR
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.RSC_FAX_NBR
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.RSC_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.ORIG_BRKR
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.ORIG_BRKR_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.ORIG_BRKR_ADDR_1
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.ORIG_BRKR_ADDR_2
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.ORIG_BRKR_CITY
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.ORIG_BRKR_POSTAL_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.ORIG_BRKR_CTRY
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.ORIG_BRKR_PHONE_NBR
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.ORIG_BRKR_FAX_NBR
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.ORIG_BRKR_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.CAPTIVE
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.CAPTIVE_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.CAPTIVE_STREET_1
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.CAPTIVE_STREET_2
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.CAPTIVE_CITY
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.CAPTIVE_ST
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.CAPTIVE_POSTAL_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.CAPTIVE_CTRY
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.CAPTIVE_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.BRKR_CONT
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.BRKR_CONT_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.BRKR_CONT_COMP_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.BRKR_CONT_COMP_NM
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.BRKR_CONT_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.ORIG_BRKR_CONT_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.MSTR_PLCY
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.MSTR_PLCY_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.MSTR_PLCY_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.MSTR_PLCY_TYPE
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.MSTR_PLCY_MTYPES
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.MSTR_PLCY_1
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.MSTR_PLCY_NAME_1
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.MSTR_PLCY_CD_1
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.MSTR_PLCY_TYPE_1
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.MSTR_PLCY_MTYPES_1
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.MSTR_PLCY_2
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.MSTR_PLCY_NAME_2
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.MSTR_PLCY_CD_2
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.MSTR_PLCY_TYPE_2
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.MSTR_PLCY_MTYPES_2
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.MSTR_PLCY_3
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.MSTR_PLCY_NAME_3
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.MSTR_PLCY_CD_3
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.MSTR_PLCY_TYPE_3
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.MSTR_PLCY_MTYPES_3
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.PLCY_SECT_DET
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.PLCY
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.PLCY_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.PLCY_ENDRSMNT_NUM
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.PLCY_NBR
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.PLCY_RENEW_OF
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.LAST_UPDT_DT
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.AWAC_PCT_SHARE
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.COMM_P_1
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.INCEPT__1
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.EXP__1
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.WRTTN_DT
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.RECVD_DT
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.BOUND_DT
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.QUOTE_DT
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.PENDLIT_DT
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.PLCY_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.UW__1
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.PLCY_ADMITTED_FLAG
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.PLCY_SECT
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.PLCY_SECT_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.SECT_STAT
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.SECT_TYPE
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.PLCY_SECT_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.COV
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.BRKRGRP
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.BRKRGRP_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.BRKRGRP_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.BRANCH
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.BRANCH_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.BRANCH_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.PROD_DEPT
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.PROD_DEPT_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.PROD_DEPT_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.ASLOB
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.ASLOB_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.ASLOB_CODE
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.NYFTZ
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.BRKR
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.BRKR_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.BRKR_ADDR_LN_5
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.BRKR_ADDR_LN_1
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.BRKR_RPII_FLG
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.BRKR_ADDR_LN_2
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.BRKR_ADDR_LN_3
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.BRKR_ADDR_LN_4
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.BRKR_REG
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.BRKR_CTRY
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.BRKR_LEGAL_NM
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.BRKR_ADDR
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.BRKR_POSTAL_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.BRKR_PHONE_NBR
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.BRKR_FAX_NBR
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.BRKR_FORTUNE_500
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.BRKR_MKT_CAP
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.BRKR_ANN_REV
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.BRKR_D_AND_B
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.BRKR_ST
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.BRKR_ADDR_NM
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.BRKR_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.BRKR_NAIC
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.BROKER_GENERAL_1
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.BROKER_GENERAL_2
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.BROKER_TOTAL_REVENUE
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.SECT
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.SECT_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.SECT_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.WRDNG
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.LOSSADJUSTER
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.SUBJ
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.PLCY_LOB
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.PLCY_LOB_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.PLCY_LOB_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.PLCY_PUC
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.PLCY_PUC_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.PLCY_PUC_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.PLCY_PROD_GRP
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.PLCY_PROD_GRP_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.PLCY_PROD_GRP_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.PLCY_PROD_DEPT
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.PLCY_PROD_DEPT_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.PLCY_PROD_DEPT_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.PLCY_PROD_SECT
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.PLCY_PROD_SECT_NAME
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.PLCY_PROD_SECT_CD
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.RISK_LOC_CTRY_PARENT
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.RISK_LOC_ST_PARENT
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.RISK_LOC_REG_PARENT
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.BROKER_EMAIL
                                                          , EDW_PREPROD.dbo.MAP_POLICY_RI.ASSRD_TICKER
                                                  FROM      EDW_PREPROD.dbo.MAP_POLICY_RI
                                                ) MAP_POLICY_CLAIM
                                    ) MAP_POLICY_CLAIM
                                  , EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW ATT_PLCY_SECT_DET_CLAIM
                                  , EDW_PREPROD.dbo.ATT_COV_EDW ATT_PLCY_COV_CLAIM
                           WHERE    MAP_POLICY_CLAIM.PLCY_SECT_DET = ATT_PLCY_SECT_DET_CLAIM.BE_ID AND MAP_POLICY_CLAIM.COV = ATT_PLCY_COV_CLAIM.BE_ID AND ATT_PLCY_COV_CLAIM.START_DATE <= GETDATE() AND ATT_PLCY_COV_CLAIM.END_DATE > GETDATE() AND ATT_PLCY_SECT_DET_CLAIM.START_DATE <= GETDATE() AND ATT_PLCY_SECT_DET_CLAIM.END_DATE > GETDATE()
                         ) T1 ON MAP_CLM.MSTR_PLCY_PARENT = T1.BE_ID
            )
            LEFT OUTER JOIN ( ( ( ( SELECT  *
                                    FROM    EDW_PREPROD.dbo.ATT_AMOUNT_RETAINED_FLAG ATT_AMOUNT_RETAINED_FLAG
                                    WHERE   ATT_AMOUNT_RETAINED_FLAG.start_date <= GETDATE() AND ATT_AMOUNT_RETAINED_FLAG.end_date > GETDATE()
                                  ) ATT_AMOUNT_RETAINED_FLAG
                                  INNER JOIN EDW_PREPROD.WHSUSR.RS_Direct_Claim RS_Direct_Claims ON ATT_AMOUNT_RETAINED_FLAG.BE_ID = RS_Direct_Claims.AMOUNT_RETAINED_FLAG_OID
                                )
                                INNER JOIN EDW_PREPROD.dbo.MAP_TIME MAP_TIME_REPORTINGDATE ON RS_Direct_Claims.REPORTING_DAY__OID = MAP_TIME_REPORTINGDATE.BE_ID
                              )
                              INNER JOIN ( SELECT   *
                                           FROM     EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY MAP_ORIGINAL_CURRENCY
                                           WHERE    MAP_ORIGINAL_CURRENCY.START_DATE <= GETDATE() AND MAP_ORIGINAL_CURRENCY.END_DATE > GETDATE()
                                         ) MAP_ORIGINAL_CURRENCY ON RS_Direct_Claims.ORIG_ORIG_CURR_OID = MAP_ORIGINAL_CURRENCY.BE_ID
                            ) ON MAP_CLM.BE_ID = RS_Direct_Claims.CLM_SECT_OID
			LEFT OUTER JOIN  (
									SELECT
										"LOOKUP_CLAIM_NOTES_CLM_TITLE_EXTN"."CLM_SECT_OID" AS "CLM_SECT_OID", 
										"LOOKUP_CLAIM_NOTES_CLM_TITLE_EXTN"."Code" AS "Code", 
										SUBSTRING("LOOKUP_CLAIM_NOTES_CLM_TITLE_EXTN"."Note", 1, 500) AS "Note"
									FROM
										"EDW_PREPROD"."dbo"."LOOKUP_CLAIM_NOTES" "LOOKUP_CLAIM_NOTES_CLM_TITLE_EXTN" 
									WHERE 
										"LOOKUP_CLAIM_NOTES_CLM_TITLE_EXTN"."Code" = '0000'
							)CLM_TITLE_EXTN2
							ON CLM_TITLE_EXTN2."CLM_SECT_OID" = MAP_CLM."BE_ID" 
								AND CLM_TITLE_EXTN2."Code" =   '0000'
   WHERE    ISNULL(ATT_AMOUNT_RETAINED_FLAG.BE_NAME, '') <> 'Retained'
		AND ISNULL(T1.PROD_DEPT_NAME, '') NOT IN ('ibind')
   GROUP BY T1.PLCY_NBR
		  , T1.PLCY_PROD_DEPT_NAME 
		  , T1.PLCY_LOB_NAME
          , MAP_CLM.CLM_MSTR_REF
          , MAP_CLM.CLAIM_SOURCE
          , MAP_CLM.CLM_NAME
          , MAP_CLM.ACTN_CD_SUBSTRING
          , MAP_CLM.CLM_HNDLR_NAME
          , MAP_CLM.CLAIMANT_NAME
          , MAP_CLM.CLM_STAT_NAME
          , MAP_CLM.EVNT_DT
          , MAP_CLM.DT_LOSS_FROM
          , MAP_CLM.ADVSD_DT
          , MAP_TIME_REPORTINGDATE.YEAR_CODE + '/' + CASE WHEN LEN(MAP_TIME_REPORTINGDATE.MONTH_OF_YEAR_CODE) = 2
                                                          THEN MAP_TIME_REPORTINGDATE.MONTH_OF_YEAR_CODE
                                                          ELSE '0' + MAP_TIME_REPORTINGDATE.MONTH_OF_YEAR_CODE
                                                     END
          , RS_Direct_Claims.CLM_TXN_ASLOB
          , MAP_CLM.LVL1_CAT_CD
          , MAP_CLM.LVL1_CAT_NAME
          , MAP_CLM.LVL2_CAT_CD
          , MAP_CLM.LVL2_CAT_NAME
          , MAP_CLM.LVL3_CAT_CD
          , MAP_CLM.LVL3_CAT_NAME
          , MAP_CLM.LOSS_AREA_CD
          , MAP_CLM.LOSS_AREA_NAME
          , MAP_ORIGINAL_CURRENCY.ORIG_CURR_CD
		  , MAP_CLM.INCIDENT_DESC
		  , CLM_TITLE_EXTN2.Note
		  , MAP_CLM.[LOSS_CAUSE_NAME]

--DELETE websure claim records with the old style claim names
--We know this delete will also remove claims with the old style claim section codes as well.
DELETE FROM aw_stg.actuarial.SAS_Claims WHERE ClmSrc = 'WEBSURE' AND ClmNm LIKE '%_AW Europe%'


	UPDATE STATISTICS AW_STG.actuarial.SAS_Claims


			-- Fix Quote nbr for claims 
   UPDATE   AW_STG.actuarial.SAS_Claims
   SET      QuoteNbr = pol.QuoteNbr
   FROM     AW_STG.actuarial.SAS_Earnings pr
            INNER JOIN AW_STG.actuarial.SAS_Policy pol ON pol.PlcyNbr = pr.PlcyNbr 
						COLLATE database_default
 					
		/*Gather info for etl_controller*/
			
        SET @v_rows_processed = ROWCOUNT_BIG()
        SET @v_last_processed_event_id = SCOPE_IDENTITY()
        SET @v_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,@v_max_event_id)

		/*Update etl_controller:*/
                       
		EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
           @pn_rows_processed = @v_rows_processed,
           @pdt_data_datetime = @v_data_datetime,
           @pdt_process_start_datetime = @v_process_start_datetime,
           @pdt_process_end_datetime = @v_process_end_datetime,
           @pn_error_number = @v_error, @ps_comment = NULL,
           @pn_max_processed_event_id = @v_max_event_id						
						
        COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0 
            BEGIN
                ROLLBACK TRANSACTION ;
            END

        SET @v_process_end_datetime = CURRENT_TIMESTAMP

        SET @v_user_message = 'Error: Loading fact table actuarial.SAS_Claim for SAS Reporting'

		/*Update etl_controller:*/

         EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
            @pn_rows_processed = @v_rows_processed,
            @pdt_process_start_datetime = @v_process_start_datetime,
            @pdt_data_datetime = @v_data_datetime,
            @pdt_process_end_datetime = @v_process_end_datetime,
            @pn_error_number = @v_error, @ps_comment = @v_user_message,
            @pn_max_processed_event_id = @v_max_event_id
            
		/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @v_process_name,
            @object_name = @v_object_name, @user_message = @v_user_message,
            @status = 0, @remedy = 'Contact Tom Quinn and Guido Govers'

		/*Raise error to SQL Agent*/

        SET @v_user_message = ERROR_MESSAGE() ;
        SET @v_error_severity = ERROR_SEVERITY() ;
        SET @v_error_state = ERROR_STATE() ;

        RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

    END CATCH	


