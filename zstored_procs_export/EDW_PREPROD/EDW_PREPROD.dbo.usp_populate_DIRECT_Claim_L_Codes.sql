-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_populate_DIRECT_Claim_L_Codes


CREATE PROCEDURE [dbo].[usp_populate_DIRECT_Claim_L_Codes]
	@source_key SMALLINT =0,
	-- default to 0 for all sources
	@load_all_periods_override BIT =0
-- If a 1 is provided it will update all periods of L-codes.
AS 


  /*****************************************************************************
   **  Name:  dbo.usp_populate_Direct_L_Codes
   *****************************************************************************
   **  Date:       Author:          Description:
   **  ----------  ---------------  --------------------------------------------
   **  2/4/2015    Max Gluzman      Initial Version
   **  2/16/2018   Russell Ines     Added logic for SD-26025 - changing the branch code without affecting the L01 code
   **  2/26/2018   Russell Ines     Reversal of SD-26025
   **  9/18/2018   Punna Gangasani  EDW-1566 Implement reversal of policy and transactions in edw2 - exclude reversal audit numbers from RSDU Update
   **  2018-09-21  Gray Eastaugh    Addition of VSIC to L10 logic
   **  2018-11-21  Gray Eastaugh    Change CATA state L10 logic to use risk location state as per Murzena
   **  2018-02-05  Gray Eastaugh    Update to include logic for EUC L10 for Sol2 (Padraig)
   **  2019-04-02  Punna Reddy      L10 Update for Takaful changes LABAUN business
   **  2019-04-08  Satyamurthy N    GD8 logic for Labuan  
   **  2020-04-14  Punna Reddy      L10 Update for LABAUN rqgulatory based on BRKR Country
   **  2020-05-11  Kanagavel A      L04 Update for claims year <2002 as 2002 in sg,hk
   **                               to update existing value for rptcurr1 if procede is 0      
   **  2020-08-21  Sekhar Mandava   Filter FWW related L02  
   **  2021-08-24  Tom Pickrell     Optimize to filter all updates on source key when one is supplied
   **  2021-09-28  Stuart Steedman  SD-165872 changed schema from dbo to cognos for ATT table
   **  2022-12-14  Tom Pickrell     Update L07 code for direct transactions for dragon assumed business for Crum and Forster, change ZZZ to CNF
   **  2024-09-24	Colin Daley		Adding L10 update for Premium AU
   **  2025-05-09	Vl.Savchuk		Updating of RS_DIRECT_* records created by current build only
   **  2025-06-01   Punna Reddy     L10 update for Arrow-Genius Claims
   *****************************************************************************/

SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
	
    DECLARE @vs_process_name VARCHAR(100) ,
        @vn_last_processed_event_id BIGINT ,
        @vn_max_event_id BIGINT ,
        @vdt_process_start_datetime DATETIME ,
        @vdt_process_end_datetime DATETIME ,
        @vn_rows_processed BIGINT ,
        @vdt_data_datetime DATETIME ,
        @vs_user_message VARCHAR(8000) ,
        @vn_error INT ,
        @vn_error_severity INT ,
        @vn_error_state INT ,
        @vs_object_name VARCHAR(50),
		 
        @REINSDESIGNATIONCODE1 varchar(10),
		@FFWWcode varchar(10)
    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP
	SET @REINSDESIGNATIONCODE1 = Null  
    Set @FFWWcode = Null 

    BEGIN TRY 

        BEGIN TRANSACTION 
	
		DECLARE @accounting_period_for_load DATETIME=( SELECT TOP 1	current_partition_date FROM EDW_PREPROD.dbo.partition_manager)

		-- 2025-05-13 Vl.Savchuk: No updates allowed for historical data - all periods must be ignored
		--IF @load_all_periods_override=1
		--	BEGIN
		--		SET @accounting_period_for_load='1980-01-01'
		--	END		

		DECLARE @build_start_datetime DATETIME = ETL.build.GetCurrentBuildStartDateTime()
		DECLARE @builds_count INT = ETL.build.GetBuildsCountForPeriod(CAST(@accounting_period_for_load AS DATE))

-- temp claim patch for Genius cat codes stored in lvl3 instead of lvl1 and using GC preface instead of already mapped cat codes
-- more permanent fix should be applied to genius front end as discussed with Ajay and Eliz
-- SD-165872 changed from dbo to cognos
SELECT 'GC' + Lvl1.LVL1_CAT_CD as JoinKey , *
INTO #tmpLvl1Fix
FROM EDW_PREPROD.cognos.ATT_LVL1_CAT Lvl1
WHERE END_DATE ='9999-12-31' AND LVL1_CAT_CD IN ('1748','1860','1754','1859')

UPDATE
clm
SET
clm.LVL1_CAT=CatFix.BE_ID,
clm.LVL1_CAT_CD=CatFix.LVL1_CAT_CD,
clm.LVL1_CAT_NAME=CatFix.BE_NAME,
clm.LVL1_CAT_QUAL='I'
FROM
	EDW_PREPROD.dbo.map_clm_EDW clm
	JOIN
	#tmpLvl1Fix CatFix ON clm.LVL3_CAT_CD collate database_default=CatFix.JoinKey
WHERE
claim_source='GENIUS'
	AND clm.LVL3_CAT_CD IN ('GC1748','GC1860','GC1754','GC1859')
	AND clm.LVL1_CAT_CD NOT IN ('1748','1860','1754','1859');
-- End fix

UPDATE  EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM 
SET
 L10= 
---SELECT  -- APE.BE_ID, MPD.MSTR_PLCY_CD , APE.SIF_OIF, MPD.RISK_LOC_ST_CD, mpd.INSRD_NAME, MTI.TRANSACTION_INSURER_CODE,
CASE 
	WHEN   CASE WHEN mpd.POLICY_SOURCE <> 'DRAGON' THEN  MPD.INSRD_CD ELSE RDC.TRANSACTION_INS_CD END ='DNA' AND mpd.RISK_LOC_CTRY_CD='CANAD' THEN  AM.ASLOBCode +  MPD.RISK_LOC_ST_CD COLLATE DATABASE_DEFAULT
	WHEN   CASE WHEN mpd.POLICY_SOURCE <> 'DRAGON' THEN  MPD.INSRD_CD ELSE RDC.TRANSACTION_INS_CD END IN ('AWAU','NUIC','DSI','DNA','VSIC','AWRE','AWAU','GAIC') THEN  AM.ASLOBCode 
--	WHEN   CASE WHEN mpd.POLICY_SOURCE <> 'DRAGON' THEN  MPD.INSRD_CD ELSE RDC.TRANSACTION_INS_CD END IN ('AWRE','AWAU','GAIC') THEN  AM.ASLOBCode 
--	WHEN   RDC.TRANSACTION_INS_CD='VSIC' THEN  rdc.CLM_TXN_ASLOB --AM.ASLOBCode 
	WHEN   CASE WHEN mpd.POLICY_SOURCE <> 'DRAGON' THEN  MPD.INSRD_CD ELSE RDC.TRANSACTION_INS_CD END IN ('PRIC','CIC','CSIC') THEN  AM.ASLOBCode + MPD.RISK_LOC_ST_CD  COLLATE DATABASE_DEFAULT
--	WHEN   CASE WHEN mpd.POLICY_SOURCE <> 'DRAGON' THEN  MPD.INSRD_CD ELSE RDC.TRANSACTION_INS_CD END ='AWLB' THEN CASE ape.SIF_OIF WHEN 'SIF' THEN 'MYTF' WHEN 'OIF' THEN 'OFGTF' ELSE '' END 
	--WHEN   CASE WHEN mpd.POLICY_SOURCE <> 'DRAGON' THEN  MPD.INSRD_CD ELSE RDC.TRANSACTION_INS_CD END ='AWLB' THEN 'MIF'
	WHEN   CASE WHEN mpd.POLICY_SOURCE <> 'DRAGON' THEN  MPD.INSRD_CD ELSE RDC.TRANSACTION_INS_CD END ='AWLB' THEN CASE WHEN APE.SIF_OIF ='RMF' THEN 'RMF' WHEN APE.SIF_OIF='ROF' THEN 'ROF'ELSE 'MIF' END

--	WHEN   CASE WHEN mpd.POLICY_SOURCE <> 'DRAGON' THEN  MPD.INSRD_CD ELSE RDC.TRANSACTION_INS_CD END ='AWSP' THEN CASE ape.SIF_OIF WHEN 'SIF' THEN 'SGTF' WHEN 'OIF' THEN 'OFGTF' ELSE '' END 
	WHEN   CASE WHEN mpd.POLICY_SOURCE <> 'DRAGON' THEN  MPD.INSRD_CD ELSE RDC.TRANSACTION_INS_CD END ='AWSP' THEN  ape.SIF_OIF  

 --   WHEN   CASE WHEN ape.POLICY_SOURCE <> 'DRAGON' THEN  MPD.INSRD_CD ELSE RDC.TRANSACTION_INS_CD END ='AWSP' AND ape.SIF_OIF='SGTF' then MPD.UW__1 +'SGTF'  
	--WHEN   CASE WHEN ape.POLICY_SOURCE <> 'DRAGON' THEN  MPD.INSRD_CD ELSE RDC.TRANSACTION_INS_CD END ='AWSP' AND ape.SIF_OIF='OFSG' then MPD.UW__1 +'OFGTF'

	WHEN   CASE WHEN mpd.POLICY_SOURCE <> 'DRAGON' THEN  MPD.INSRD_CD ELSE RDC.TRANSACTION_INS_CD END ='AWAS' THEN ''
	WHEN   CASE WHEN mpd.POLICY_SOURCE <> 'DRAGON' THEN  MPD.INSRD_CD ELSE RDC.TRANSACTION_INS_CD END ='AWAL'  then  MPD.UW__1
	WHEN   CASE WHEN mpd.POLICY_SOURCE <> 'DRAGON' THEN  MPD.INSRD_CD ELSE RDC.TRANSACTION_INS_CD END ='AWLL' AND COALESCE(apae.AFFILIATE_BRANCH_CD, mpd.BRANCH_CD  ) ='LLYMIA'  then  MPD.UW__1
	WHEN   CASE WHEN mpd.POLICY_SOURCE <> 'DRAGON' THEN  MPD.INSRD_CD ELSE RDC.TRANSACTION_INS_CD END ='AWLL' AND COALESCE(apae.AFFILIATE_BRANCH_CD, mpd.BRANCH_CD  ) ='SNGLYD' AND ape.SIF_OIF='SIF' then MPD.UW__1 +'SGTF'  
	WHEN   CASE WHEN mpd.POLICY_SOURCE <> 'DRAGON' THEN  MPD.INSRD_CD ELSE RDC.TRANSACTION_INS_CD END ='AWLL' AND COALESCE(apae.AFFILIATE_BRANCH_CD, mpd.BRANCH_CD  ) ='SNGLYD' AND ape.SIF_OIF='OIF' then MPD.UW__1 +'OFGTF'
	WHEN   CASE WHEN mpd.POLICY_SOURCE <> 'DRAGON' THEN  MPD.INSRD_CD ELSE RDC.TRANSACTION_INS_CD END ='AWLL' then MPD.UW__1
	ELSE  CASE WHEN DL1M.MBU IS NULL THEN 'ZZZ' ELSE '' END 
 END 
  +
				CASE
					WHEN  CASE WHEN mpd.POLICY_SOURCE <> 'DRAGON' THEN  MPD.INSRD_CD ELSE RDC.TRANSACTION_INS_CD END IN ('AWLB') THEN
																			CASE WHEN mpd.BRKR_CTRY = 'LABUAN' THEN 'L'
					                                                        WHEN mpd.BRKR_CTRY = 'MALAYSIA' THEN 'M'
																			ELSE 'O'
																			END
					WHEN  CASE WHEN mpd.POLICY_SOURCE <> 'DRAGON' THEN  MPD.INSRD_CD ELSE RDC.TRANSACTION_INS_CD END IN ('AWSP','AWLB') AND mpd.RISK_LOC_CTRY_NAME IN ('BRUNEI', 'CAMBODIA', 'INDONESIA', 'LAOS', 'Malaysia','MYANMAR', 'PHILIPPINE ISLANDS', 'THAILAND', 'VIETNAM (NORTH)','VIETNAM','PHILIPPINES')  THEN 'A'
					WHEN  CASE WHEN mpd.POLICY_SOURCE <> 'DRAGON' THEN  MPD.INSRD_CD ELSE RDC.TRANSACTION_INS_CD END IN ('AWSP') AND mpd.RISK_LOC_CTRY_NAME IN ('Singapore') THEN 'S'
					WHEN  CASE WHEN mpd.POLICY_SOURCE <> 'DRAGON' THEN  MPD.INSRD_CD ELSE RDC.TRANSACTION_INS_CD END IN ('AWSP','AWLB') THEN 'O'
					ELSE ''
				END
				+
				CASE 
					WHEN  CASE WHEN mpd.POLICY_SOURCE <> 'DRAGON' THEN  MPD.INSRD_CD ELSE RDC.TRANSACTION_INS_CD END IN ('AWSP','AWLB') THEN 
					sol.mas_CLASS
					ELSE ''
				END
 
 
 
 --AS l10
 ,L01=ISNULL(DL1M.l1,'ZZZ')--, leg.mbu,LOB.TRANSACTION_LINE_OF_BUSIN,LOB.TRANSACTION_LOB_NAME 
 ,mbu=ISNULL(DL1M.MBU,'ZZZ')
 ,RPTCURR1_CD=ISNULL(DL1M.RPT_CURR_CODE_1,'ZZZ')
 --,RPTCURR1 = 1/RT1.RATE
 ,RPTCURR1 = IIF((rdc.source_key IN (4,5,6,7,9,10,17) OR rdc.UW_POLICY_SOURCE IN ('PREMIUM')) AND ISNULL(RDC.IS_PROCEDE,0)=0 ,RPTCURR1,CAST( RTOCUSD.ExchangeRate * ( 1/RT1.ExchangeRate) AS FLOAT))
 ,RPTCURR2_CD=ISNULL(DL1M.RPT_CURR_CODE_2,'ZZZ')
 --,RPTCURR2= 1/RT2.RATE
 ,RPTCURR2= IIF((rdc.source_key IN (4,5,6,7,9,10,17) OR rdc.UW_POLICY_SOURCE IN ('PREMIUM')),RPTCURR2,CAST(RTOCUSD.ExchangeRate * (1/RT2.ExchangeRate) AS FLOAT))

  ,SETTL_RPTCURR1 = CAST(SRTOCUSD.ExchangeRate  * ( 1/SRT1.ExchangeRate) AS FLOAT)
  ,SETTL_RPTCURR2=  CAST(SRTOCUSD.ExchangeRate  * ( 1/SRT2.ExchangeRate) AS FLOAT)
 -- one for master and affiliate 
 -- always use master business type
  ,l02=isnull(DL2M.L2,'ZZZ')
 --,l02= CASE 
	--		WHEN APE.MasterAffiliateFlag IN ('A','M')  AND  APE.US_BUSINESS_TYPE_FLAG   IN ('B','S','I') AND MPD.BRCHGRP_CD      IN ('USA','BERMUDA')   THEN 'NM' +MPD.ASSMD_DIRECT_CD 
	--		WHEN APE.MasterAffiliateFlag IN ('A','M')  AND  APE.US_BUSINESS_TYPE_FLAG   IN ('B','S','I') AND MPD.BRCHGRP_CD  NOT IN ('USA','BERMUDA')   THEN 'GM' +MPD.ASSMD_DIRECT_CD 			
	--		ELSE  isnull(DLM.L2,'ZZZ')
	--	END-- ,BUSINESSTYPECODE AS T1 ,MPD.ASSMD_DIRECT_CD, 
 ,l03=ISNULL(DL3M.l3,'ZZZ')--,TXN_PROD_DEPT_CD, MPD.LOB_CD,
 ,l04= CASE WHEN DL1M.MBU IS NULL THEN 'ZZZ' ELSE  DL4M.l4 END --YEAR(DT_LOSS_FROM) AccidentYear, ISNULL( LVL1_CAT_CD, LVL2_CAT_CD), CLM.CLAIM_SOURCE, 
 --,l05=d5.L05
 ,l06=ISNULL(D6.l6,'ZZZ') --,BR.TXN_BRCH_NAME,BR.TXN_BRCH_CD,CLM.CLAIM_SOURCE, 
 ,l07=SOL.Fairfax_LOB_LCode+ isnull(PG.FairFaxAbbrv_Code,'ZZZ') collate database_default  
-- ,GD1=IIF( CLM_TXN_HDR LIKE '%PROCEDE%','Procede',ISNULL(APE.POLICY_SOURCE,'ZZZ'))
,GD1=ISNULL(CLM.CLAIM_SOURCE,'ZZZ')
--ASLOB.TRANSACTION_ASLOB_CODE , AM.ASLOBCode, MPD.ASSRD_ST, MPD.RISK_LOC_ST_CD
-- ,TXN_PROD_DEPT_CD, TXN_PROD_DEPT_NM,  CLM_SECT_OID 
 ,gd8= CASE CASE WHEN mpd.POLICY_SOURCE <> 'DRAGON' THEN  MPD.INSRD_CD ELSE RDC.TRANSACTION_INS_CD END
		 WHEN 'AWSP' THEN ISNULL(DG8M.[GD8-SG],'OTHERS')
		 WHEN 'AWLB' THEN ISNULL(DG8M.[GD8-SG],'OTHERS') 
	     WHEN 'AWAS' THEN ISNULL(DG8M.[GD8-HK],'OTHERS') 
		 ELSE ''
		end
  ,GL_monthly_rate=RTOCUSD.ExchangeRate
  ,clm_res_usd_GL_monthly=rdc.CLM_RES_ORIG * RTOCUSD.ExchangeRate
  ,clm_res_ri_usd_GL_monthly=RDC.CLM_RES_RI_ORIG * RTOCUSD.ExchangeRate 
 ,ActuarialLOB= iif (isnull(APE.AwwFlag,'N') <> 'Y', alm.actuariallob+iif( CASE WHEN mpd.POLICY_SOURCE <> 'DRAGON' THEN  MPD.INSRD_CD ELSE RDC.TRANSACTION_INS_CD END='DNA' AND  mpd.RISK_LOC_CTRY_CD='CANAD','-CAN','') collate database_default,RDC.ActuarialLOB collate database_default)
 FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM RDC
	left join EDW_PREPROD.dbo.MAP_PARTICIPANT_EDW MPE on RDC.PART_OID = MPE.BE_ID and MPE.END_DATE = '12/31/9999'
	left join [MDS].[mdm].[Participant] P on P.code=MPE.PART_CD collate database_default
	left join [MDS].[mdm].Participant_Groups PG on P.[Participant Group_ID]=PG.ID
	LEFT JOIN EDW_PREPROD..solvency_II_regulatory_lookup SOL ON SOL.solvency_II_regulatory_key=RDC.solvency_II_regulatory_key
	LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ORGCUR on ORGCUR.BE_ID = RDC.ORIG_ORIG_CURR_OID
	LEFT JOIN EDW_PREPROD..MAP_POLICY_DIRECT MPD ON MPD.BE_ID=RDC.DIRECT_MSTR_PLCY_OID-- AND MPD.END_DATE='9999-12-31'
	left outer join EDW_PREPROD.cognos.att_brkr ABE on ABE.old_be_id=MPD.BRKR and ABE.end_date = '9999-12-31 00:00:00.000'
	left outer join EDW_PREPROD.dbo.MAP_AAO_BROKER_TYPE MAB on MAB.CompanyCode = ABE.BRKR_CD collate database_default
	left outer join DM_DataStandard..DirectGD8Mapping DG8M on MAB.BrokerTypeCode = DG8M.Broker_Type_Code and isnull(ABE.[role],'')=isnull(nullif(DG8M.PartyRole,''),isnull(abe.[role],'')) collate database_default
	left outer join DM_DataStandard..DirectL5ClaimMapping D5 on D5.ProductDepartmentCode= MPD.PLCY_PROD_DEPT_CD and d5.LOBCode=mpd.LOB_CD
	LEFT OUTER JOIN DM_DataStandard.[SunGL].[ASLOBMap] AM ON AM.EdwASLOBCode=rdc.CLM_TXN_ASLOB COLLATE DATABASE_DEFAULT
	LEFT JOIN EDW_PREPROD..MAP_CLM_EDW CLM ON RDC.CLM_SECT_OID=CLM.BE_ID --AND CLM.END_DATE='9999-12-31'
	LEFT JOIN EDW_PREPROD..ATT_PLCY_EDW APE ON APE.MSTR_PLCY_CD=MPD.MSTR_PLCY_CD AND APE.END_DATE='9999-12-31'
	LEFT JOIN EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW APAE ON APAE.PLCY_NBR= MPD.PLCY_NBR
OUTER APPLY (SELECT TOP 1
		*
	FROM DM_DataStandard.dbo.DirectL1Mapping DL1M
	WHERE 1=1
		AND ISNULL(NULLIF(CAST(DL1M.LegalEntityCode  AS VARCHAR(100)),'%') ,IIF(mpd.POLICY_SOURCE='Dragon',RDC.TRANSACTION_INS_CD,MPD.INSRD_CD) COLLATE DATABASE_DEFAULT ) = IIF(mpd.POLICY_SOURCE='Dragon',RDC.TRANSACTION_INS_CD,MPD.INSRD_CD) COLLATE DATABASE_DEFAULT
		AND ISNULL(NULLIF(CAST(DL1M.BranchCode       AS VARCHAR(100)),'%') ,ISNULL(  COALESCE(apae.AFFILIATE_BRANCH_CD, mpd.BRANCH_CD COLLATE DATABASE_DEFAULT )        ,''))		 = ISNULL(COALESCE(apae.AFFILIATE_BRANCH_CD, mpd.BRANCH_CD COLLATE DATABASE_DEFAULT )     ,'')
		AND ISNULL(NULLIF(CAST(DL1M.RISK_LOC_CTRY_CD AS VARCHAR(100)),'%') ,ISNULL(mpd.RISK_LOC_CTRY_CD,'') )	     = ISNULL(mpd.RISK_LOC_CTRY_CD,'')
	ORDER BY Priority_Key DESC  ) DL1M

OUTER APPLY (SELECT TOP 1
		*
	FROM DM_DataStandard.dbo.DirectL2Mapping DL2M
	WHERE 1=1
		AND ISNULL(NULLIF(CAST(DL2M.BranchCode       AS VARCHAR(100)),'%') ,ISNULL(mpd.BRANCH_CD COLLATE DATABASE_DEFAULT,''))				 = ISNULL(mpd.BRANCH_CD COLLATE DATABASE_DEFAULT,'')
		AND ISNULL(NULLIF(CAST(DL2M.awwflag       AS VARCHAR(100)),'%') ,ISNULL(APE.AwwFlag,''))				 = ISNULL(APE.AwwFlag,'')
		AND ISNULL(NULLIF(CAST(DL2M.ASSMD_DIRECT_CD  AS VARCHAR(100)),'%') ,ISNULL(MPD.ASSMD_DIRECT_CD,''))				 = ISNULL(MPD.ASSMD_DIRECT_CD,'')
		AND ISNULL(NULLIF(CAST( DL2M.prod_dept_cd   AS VARCHAR(100)),'%') ,ISNULL( MPD.PLCY_PROD_DEPT_CD ,''))				 = ISNULL(MPD.PLCY_PROD_DEPT_CD ,'')
		AND ISNULL(NULLIF(CAST(DL2M.fwwflag   AS VARCHAR(100)),'%') ,ISNULL( LEFT(@FFWWcode,1),''))				 = ISNULL( IIF(LEFT(@FFWWcode,1) ='S' AND @REINSDESIGNATIONCODE1 <>'RD104','S',IIF(LEFT(@FFWWcode,1) IN ('S','P'),'P','')),'')
		AND ISNULL(NULLIF(CAST(DL2M.RD1   AS VARCHAR(100)),'%') ,ISNULL(IIF((@REINSDESIGNATIONCODE1 ='RD104' AND @FFWWcode IS Not NULL ),'','Y'),''))				 =  ISNULL(IIF((@REINSDESIGNATIONCODE1 ='RD104' AND @FFWWcode IS Not NULL ),'','Y'),'') COLLATE DATABASE_DEFAULT
	ORDER BY Priority_Key DESC  ) DL2M
	LEFT JOIN DM_DataStandard.dbo.DirectL6Mapping D6 ON mpd.BRANCH_CD= D6.branchcode
	LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES RTOCUSD ON RTOCUSD.ISOCode COLLATE DATABASE_DEFAULT=ORGCUR.ORIG_CURR_CD AND RTOCUSD.JoinMonth=FORMAT( RDC.accounting_period_date, 'yyyy/MM', 'en-US' )
	LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES RT1 ON RT1.ISOCode COLLATE DATABASE_DEFAULT=DL1M.RPT_CURR_CODE_1 AND RT1.JoinMonth=FORMAT( RDC.accounting_period_date, 'yyyy/MM', 'en-US' )
	LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES RT2 ON RT2.ISOCode COLLATE DATABASE_DEFAULT=DL1M.RPT_CURR_CODE_2 AND RT2.JoinMonth=FORMAT( RDC.accounting_period_date, 'yyyy/MM', 'en-US' )

	LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES SRTOCUSD ON SRTOCUSD.ISOCode COLLATE DATABASE_DEFAULT=RDC.SettCurrCode AND SRTOCUSD.JoinMonth=FORMAT( RDC.accounting_period_date, 'yyyy/MM', 'en-US' )
	LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES SRT1 ON SRT1.ISOCode COLLATE DATABASE_DEFAULT=DL1M.RPT_CURR_CODE_1 AND SRT1.JoinMonth=FORMAT(RDC.accounting_period_date, 'yyyy/MM', 'en-US' )
	LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES SRT2 ON SRT2.ISOCode COLLATE DATABASE_DEFAULT=DL1M.RPT_CURR_CODE_2 AND SRT2.JoinMonth=FORMAT( RDC.accounting_period_date, 'yyyy/MM', 'en-US' )   


 OUTER APPLY (SELECT TOP 1
		*
	FROM DM_DataStandard.dbo.DirectL3Mapping DL3M
	WHERE 1=1
		AND ISNULL(NULLIF(CAST( DL3M.prod_dept_cd   AS VARCHAR(100)),'%') ,ISNULL( MPD.PLCY_PROD_DEPT_CD ,''))				 = ISNULL(MPD.PLCY_PROD_DEPT_CD ,'')
		AND ISNULL(NULLIF(CAST(DL3M.lob_cd AS VARCHAR(100)),'%'),ISNULL(MPD.PLCY_LOB_CD,''))= ISNULL(MPD.PLCY_LOB_CD,'')
		AND ISNULL(NULLIF(CAST(DL3M.legalentitycode AS VARCHAR(100)),'%'),ISNULL( IIF(mpd.POLICY_SOURCE<>'Dragon',MPD.INSRD_CD,RDC.TRANSACTION_INS_CD) COLLATE DATABASE_DEFAULT,''))= ISNULL( IIF(mpd.POLICY_SOURCE<>'Dragon',MPD.INSRD_CD,RDC.TRANSACTION_INS_CD) COLLATE DATABASE_DEFAULT,'')
		AND ISNULL(NULLIF(CAST(DL3M.BranchCode       AS VARCHAR(100)),'%') ,ISNULL(mpd.BRANCH_CD,''))				 = ISNULL(mpd.BRANCH_CD,'')
		AND ISNULL(NULLIF(CAST(DL3M.BusinessType  AS VARCHAR(100)),'%') ,ISNULL(APE.US_BUSINESS_TYPE_FLAG,'')) = ISNULL(APE.US_BUSINESS_TYPE_FLAG,'')
	ORDER BY Priority_Key DESC  )  DL3M

OUTER APPLY (SELECT TOP 1
		*
	FROM DM_DataStandard.dbo.L4Mapping DL4M
	WHERE  ISNULL(NULLIF(DL4M.accidentyear,'%'),ISNULL(YEAR(DT_LOSS_FROM),'') ) = ISNULL(YEAR(DT_LOSS_FROM),'')
		AND ISNULL(NULLIF(CAST(DL4M.cat_key AS VARCHAR(100)),'%'),coalesce(NULLIF(LVL1_CAT_CD,'-9999'), NULLIF(LVL2_CAT_CD,'-9999'),'') ) = coalesce(NULLIF(LVL1_CAT_CD,'-9999'), NULLIF(LVL2_CAT_CD,'-9999'),'')
		AND ISNULL(NULLIF(CAST(DL4M.Source_System AS VARCHAR(100)),'%'),ISNULL(mpd.POLICY_SOURCE,''))= ISNULL(mpd.POLICY_SOURCE,'')
	ORDER BY Priority_Key DESC  ) DL4M

OUTER APPLY (SELECT TOP 1
		*
	FROM DM_DataStandard.dbo.ActuarialLobMap ALM
	WHERE  ISNULL(NULLIF(alm.L01,'%'),ISNULL(DL1M.l1,'ZZZ' )) = ISNULL(DL1M.l1,'ZZZ' ) collate database_default
		and isnull(NULLIF(ALM.L03,'%'),ISNULL(DL3M.l3,'ZZZ'))  = isnull(DL3M.l3,'ZZZ') collate database_default
		and isnull(NULLIF(ALM.l06,'%'),ISNULL(D6.l6,'ZZZ'))    = isnull(D6.l6,'ZZZ') collate database_default
		and isnull(NULLIF(ALM.FINPRODGROUP,'%'),ISNULL(rdc.FINPRODGROUP,''))    = isnull(rdc.FINPRODGROUP,'') collate database_default
		and isnull(NULLIF(ALM.TransactionBranchCode,'%'),ISNULL(mpd.BRANCH_CD,''))    = isnull(mpd.BRANCH_CD,'') collate database_default
		and isnull(NULLIF(ALM.lob_cd,'%'),ISNULL(mpd.LOB_CD,''))    = isnull(mpd.LOB_CD,'') collate database_default
		and isnull(NULLIF(ALM.PolicyCoverageType,'%'),ISNULL(mpd.PLCY_COV_TYPE_CD,''))    = isnull(mpd.PLCY_COV_TYPE_CD,'') collate database_default
		and isnull(NULLIF(ALM.source_key,-1),ISNULL(RDC.source_key,0))    =ISNULL(RDC.source_key,0)

	ORDER BY ALM.ActuarialLobMapId DESC  ) ALM

WHERE RDC.accounting_period_date = @accounting_period_for_load
	AND (RDC.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(RDC.accounting_period_date, RDC.insert_datetime, @builds_count) = 1 )
	-- and rdc.source_key='9'
	-- if source_key is default, select all sources, if not select just specified source key
	AND EXISTS ( SELECT 1
	FROM insight.dbo.sources ISB
	WHERE ISNULL(RDC.source_KEY,0) =  IIF(@source_key=0,ISNULL(RDC.source_key,0),@source_key)
		AND ISNULL(rdc.source_key,0) =  IIF(   NULLIF(RDC.source_key,0) IS NULL,0,isb.source_key))
	--Exclude Reversal audit numbers
	AND NOT EXISTS (SELECT 1
	FROM EDW_PREPROD.edw2.audit_numbers_to_reverse AS anr
	WHERE '-'+anr.edw_audit_number =  RDC.audit_number
		AND anr.source_key = RDC.source_key
		AND anr.reversal_new_flag = 'reversal'
		AND anr.fact_type = 'claim')
 
 /*
 			update 
                   RDC
            SET
                ActuarialLOB=isnull(act_lob.actuarialLOB,'Uncoded')
            FROM EDW_PREPROD.[WHSUSR].RS_DIRECT_CLAIM RDC (NOLOCK)
	LEFT JOIN EDW_PREPROD..MAP_POLICY_DIRECT pol ON pol.BE_ID=RDC.DIRECT_MSTR_PLCY_OID
	left join edw_preprod.dbo.att_plcy_edw att_plcy on att_plcy.mstr_plcy_cd=pol.mstr_plcy_cd
	left outer join EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW Aff on att_plcy.PLCY_NBR=aff.plcy_nbr
	left outer join (SELECT *
	FROM edw_staging.dbo.stg_cbe_policy_act_lob
	WHERE ISNULL(MasterAffiliateFlag,'') in ('M','A','S'))act_lob
	on  pol.branch_cd=act_lob.BranchCode collate database_default
		and pol.insrd_cd=act_lob.InsurerCode collate database_default
		and pol.PLCY_PROD_GRP_NAME=act_lob.ProductGroupName collate database_default
		and pol.PLCY_PROD_DEPT_NAME=act_lob.ProductDepartmentName collate database_default
		and pol.PLCY_PROD_SECT_NAME=act_lob.SectionName collate database_default
		and pol.PLCY_COV_TYPE_NAME=act_lob.PolicyCoverageType collate database_default
		and ISNULL(att_plcy.masteraffiliateflag,'-9999')=ISNULL(act_lob.MasterAffiliateFlag,'-9999') collate database_default
		and ISNULL(aff.affiliate_branch_cd,'Uncoded')=ISNULL(act_lob.affiliate_branch_cd,'Uncoded') collate database_default
            where RDC.accounting_period_date >= @accounting_period_for_load
	-- if source_key is default, select all sources, if not select just specified source key
	AND EXISTS ( SELECT 1
	FROM insight.dbo.sources ISB
	WHERE ISNULL(RDC.source_KEY,0) =  IIF(@source_key=0,ISNULL(RDC.source_key,0),@source_key)
		AND ISNULL(RDC.source_key,0) =  IIF(  NULLIF(RDC.source_key,0) IS NULL,0,isb.source_key))
	AND isnull(pol.PLCY_PROD_SECT_NAME,'') <> 'Not classified at this level' and isnull(att_plcy.AwwFlag,'N')='Y'

 			update 
                   RDC
            SET
                    ActuarialLOB=isnull(act_lob.actuarialLOB,'Uncoded')
            FROM EDW_PREPROD.[WHSUSR].RS_DIRECT_CLAIM RDC (NOLOCK)
	left JOIN EDW_PREPROD..MAP_POLICY_DIRECT pol ON pol.BE_ID=RDC.DIRECT_MSTR_PLCY_OID
	left join edw_preprod.dbo.att_plcy_edw att_plcy on att_plcy.mstr_plcy_cd=pol.mstr_plcy_cd
	left outer join EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW Aff on  att_plcy.PLCY_NBR=aff.plcy_nbr left outer join
	(SELECT *
	FROM edw_staging.dbo.stg_cbe_policy_act_lob
	WHERE ISNULL(MasterAffiliateFlag,'') in ('M','A','S') AND ISNULL(CanadaFlag,'N')='Y')act_lob
	on  pol.branch_cd=act_lob.BranchCode collate database_default
		and pol.insrd_cd=act_lob.InsurerCode collate database_default
		and pol.PLCY_PROD_GRP_NAME=act_lob.ProductGroupName collate database_default
		and pol.PLCY_PROD_DEPT_NAME=act_lob.ProductDepartmentName collate database_default
		and pol.PLCY_PROD_SECT_NAME=act_lob.SectionName collate database_default
		and pol.PLCY_COV_TYPE_NAME=act_lob.PolicyCoverageType collate database_default
		and ISNULL(att_plcy.masteraffiliateflag,'-9999')=ISNULL(act_lob.MasterAffiliateFlag,'-9999') collate database_default
		and ISNULL(aff.affiliate_branch_cd,'Uncoded')=ISNULL(act_lob.affiliate_branch_cd,'Uncoded') collate database_default
		AND CASE WHEN pol.RISK_LOC_CTRY_NAME='CANADA' THEN 'Y' ELSE 'N' END = CASE WHEN act_lob.CanadaFlag='Y' THEN 'Y' ELSE 'N' END
            where RDC.accounting_period_date >= @accounting_period_for_load
	-- if source_key is default, select all sources, if not select just specified source key
	AND EXISTS ( SELECT 1
	FROM insight.dbo.sources ISB
	WHERE ISNULL(RDC.source_KEY,0) =  IIF(@source_key=0,ISNULL(RDC.source_key,0),@source_key)
		AND ISNULL(RDC.source_key,0) =  IIF(  NULLIF(RDC.source_key,0) IS NULL,0,isb.source_key))
	AND isnull(pol.PLCY_PROD_SECT_NAME,'') <> 'Not classified at this level' and isnull(att_plcy.AwwFlag,'N')='Y'
	AND isnull(Pol.RISK_LOC_CTRY_NAME,'')='CANADA' AND isnull(Pol.INSRD_CD,'')='DNA'
*/

 --- update trade credit aslob to 280 for USC 
 UPDATE RDC SET CLM_TXN_ASLOB='280',L10='280'
 FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM RDC
 WHERE RDC.accounting_period_date = @accounting_period_for_load
	AND (RDC.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(RDC.accounting_period_date, RDC.insert_datetime, @builds_count) = 1 )
	-- if source_key is default, select all sources, if not select just specified source key
	AND EXISTS ( SELECT 1
	FROM insight.dbo.sources ISB
	WHERE ISNULL(RDC.source_KEY,0) =  IIF(@source_key=0,ISNULL(RDC.source_key,0),@source_key)
		AND ISNULL(RDC.source_key,0) =  IIF(  NULLIF(RDC.source_key,0) IS NULL,0,isb.source_key))
	and mbu='USC' and l03 in ('CCM0101','CCM0103')
	and CLM_TXN_ASLOB='0'



-- EUC Sol2 L10 update -- Gray E. Feb 5th, 2018
UPDATE 
	rsc 
SET 
	L10=ISNULL(NULLIF(CAST(Sol2Map.[EUC L10 Coding] AS VARCHAR(5)),''),'ZZZ')
FROM
	EDW_PREPROD.whsusr.RS_DIRECT_CLAIM rsc
	LEFT JOIN EDW_PREPROD.dbo.solvency_II_regulatory_lookup sol2Lookup
	ON rsc.solvency_II_regulatory_key=sol2Lookup.solvency_II_regulatory_key
	LEFT JOIN mds.mdm.Solvency_Class Sol2Map
	ON sol2Lookup.[EIOPA_(AWAC_Europe_-_Solvency_II_Lines_of_business)]=Sol2Map.[Eiopa Line of Business] COLLATE DATABASE_DEFAULT AND Sol2Map.VersionFlag='Current'
 WHERE rsc.accounting_period_date = @accounting_period_for_load
	AND (rsc.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rsc.accounting_period_date, rsc.insert_datetime, @builds_count) = 1 )
	-- if source_key is default, select all sources, if not select just specified source key
	AND EXISTS ( SELECT 1
	FROM insight.dbo.sources ISB
	WHERE ISNULL(rsc.source_KEY,0) =  IIF(@source_key=0,ISNULL(rsc.source_key,0),@source_key)
		AND ISNULL(rsc.source_key,0) =  IIF(  NULLIF(rsc.source_key,0) IS NULL,0,isb.source_key))
	AND rsc.MBU='EUC'


		
 --- update GD1 for Procede ADJS
UPDATE RDC
SET GD1 = 'PRCEDE ADJ'
FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM RDC 
WHERE RDC.accounting_period_date = @accounting_period_for_load
	AND (RDC.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(RDC.accounting_period_date, RDC.insert_datetime, @builds_count) = 1 )
	-- if source_key is default, select all sources, if not select just specified source key
	AND EXISTS ( SELECT 1
	FROM insight.dbo.sources ISB
	WHERE ISNULL(RDC.source_KEY,0) =  IIF(@source_key=0,ISNULL(RDC.source_key,0),@source_key)
		AND ISNULL(RDC.source_key,0) =  IIF(  NULLIF(RDC.source_key,0) IS NULL,0,isb.source_key))
	AND CLM_TXN_HDR LIKE '%RSRV_ADJ%'
	and GD1 != 'PRCEDE ADJ'


---specific system update of sg,hk L04 to 2002 when claim dates are <2002 --run if only source key in (5,7)
If @source_key in (5,7)
	begin
	UPDATE  RSDC
			SET     RSDC.L04 = '2002'
			FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM RSDC
		INNER JOIN EDW_PREPROD.dbo.MAP_CLM_EDW AS mce ON mce.BE_ID = RSDC.CLM_SECT_OID
			WHERE   RSDC.source_key = @source_key
		AND RSDC.accounting_period_date = @accounting_period_for_load
		AND (RSDC.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(RSDC.accounting_period_date, RSDC.insert_datetime, @builds_count) = 1 )
		AND mce.CLAIM_SOURCE = 'PREMIUM'
		AND mce.DT_LOSS_FROM < '2002-01-01'
		AND RSDC.L04 < '2002'
end

-- Update L07 code for direct transactions for dragon assumed business for Crum and Forster
IF @source_key in (0,3)
BEGIN
	UPDATE RSDC
	set L07 = replace(L07, 'ZZZ', 'CNF')
	FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM RSDC
		INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT pol on RSDC.DIRECT_MSTR_PLCY_OID = pol.BE_ID
		INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW ATT_PLCY ON POL.MSTR_PLCY_CD = ATT_PLCY.MSTR_PLCY_CD AND ATT_PLCY.END_DATE = '12/31/9999'
	WHERE RSDC.source_key = 3
	and RSDC.accounting_period_date = @accounting_period_for_load
	AND (RSDC.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(RSDC.accounting_period_date, RSDC.insert_datetime, @builds_count) = 1 )
	and RSDC.ceded_mstr_plcy_oid = '9033237'
	AND ATT_PLCY.CEDENT_CARRIER = 'United States Fire Insurance Company'
END

-- Update L10 codes for L01 = AOZ (premium.map_L10)
	UPDATE rsdc
	SET L10 = ISNULL(lkp.L10, 'zzz') 
	FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM  rsdc 
	INNER JOIN EDW_PREPROD..MAP_POLICY_DIRECT mpd ON rsdc.DIRECT_MSTR_PLCY_OID = mpd.BE_ID
	LEFT JOIN DM_DataStandard.premium.map_L10 lkp ON rsdc.L01 = lkp.L01 AND rsdc.l02 = lkp.l02 AND rsdc.l03 = lkp.L03 
		AND COALESCE(NULLIF(mpd.LOB_NAME,'Not classified at this level'),mpd.PLCY_LOB_NAME) COLLATE DATABASE_DEFAULT = lkp.LOB_NAME
	WHERE rsdc.accounting_period_date = @accounting_period_for_load 
	AND (rsdc.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rsdc.accounting_period_date, rsdc.insert_datetime, @builds_count) = 1 )
	AND rsdc.L01 = 'AOZ'

		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                         @vn_max_event_id)
                                         
		SELECT @vdt_data_datetime = (SELECT sql_date
	FROM etl.dbo.DAY
	WHERE today = 1)    

		/*Update etl_controller:*/
                       
		EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
           @pn_rows_processed = @vn_rows_processed,
           @pdt_data_datetime = @vdt_data_datetime,
           @pdt_process_start_datetime = @vdt_process_start_datetime,
           @pdt_process_end_datetime = @vdt_process_end_datetime,
           @pn_error_number = @vn_error, @ps_comment = NULL,
           @pn_max_processed_event_id = @vn_max_event_id						
						
        COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0 
            BEGIN
	ROLLBACK TRANSACTION ;
END

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

        SET @vs_user_message = 'Error: Loading destination_table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

         EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id
            
		/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE() ;
        SET @vn_error_severity = ERROR_SEVERITY() ;
        SET @vn_error_state = ERROR_STATE() ;

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH	

