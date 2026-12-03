-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_populate_DIRECT_UNDERWRITING_L_Codes

 
CREATE  PROCEDURE [dbo].[usp_populate_DIRECT_UNDERWRITING_L_Codes]
	@source_key SMALLINT =0, -- default to 0 for all sources
	@load_all_periods_override BIT =0 -- If a 1 is provided it will update all periods of L-codes.
AS 

	/*****************************************************************************
	**		Name:	dbo.usp_populate_Direct_L_Codes
	**		Desc:	
	**		Tables:  
	**			dbo.tablename
	**
		 			describe why tables is used
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		2/4/2015	Max Gluzman		Initial Version
	**
	**		2/16/2018	Russell Ines	Added logic for SD-26025 - changing the branch code without affecting the L01 code
	**		2/26/2018	Russell Ines	Reversal of SD-26025
	**      9/18/2018   Punna Gangasani EDW-1566 Implement reversal of policy and transactions in edw2 - exclude reversal audit numbers from RSDU Update
			2018-09-21	Gray Eastaugh	Add Vantapro company
			2018-11-21	Gray Eastaugh	Change cata logic to use risk location state code instead of assured state code (as per Murzena)
			2019-01-22 Robert Mc Gonigle    Add code to prevent Websure records with 'Unknown' policy numbers getting assigned a GD1 value of 'Genius'.
			2019-02-05	Gray Eastaugh	Update to add logic for EUC - L10 solvency 2 coding (Padraig)
			2019-04-02  Punna Reddy     L10 Update for Takaful changes LABAUN business
			2020-01-14  Tom Pickrell    add accounting period filter for Vault business type update
			2020-04-14  Punna Reddy     L10 Update for LABAUN rqgulatory based on BRKR Country
			2020-05-11  Kanagavel A     To update existing value for rptcurr1 if procede is 0

			2020-07-21  Sekhar Mandava	populating the FWW flag for Genius EDW1 
			2020-10-08  Sekhar Mandava	including Genius EDW1  and FFWW

			2020-08-12  Satish Chappidi	Update Gd1 based on TRANS_REF2 for incorporating Unqork data
			2020-10-13  Satish Chappidi	Update Gd1 based on DRsource and remove logic updating it from TRANS_REF2
			2021-08-24  Tom Pickrell	Optimize to filter all updates on source key when one is supplied
			2021-09-23  Masha Shtaveman exclude Minimum Ceded Net Premium
			2022-12-14  Tom Pickrell	Update L07 code for direct transactions for dragon assumed business for Crum and Forster, change ZZZ to CNF
			2024-08-29	Kanagavel		Adding rptcurr1 and rptcurr1_cd update for mincede source
			2024-09-24	Colin Daley		Adding L10 update for Premium AU
			2024-12-11	Colin Daley		GOLD-84 Adding exception for HK mortgage pre-acq L codes
    **		2025-05-09	Vl.Savchuk		DENG-59 Updating of RS_DIRECT_* records created by current build only
	******************************************************************************/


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
        @vs_object_name VARCHAR(50)

    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP


    BEGIN TRY 

        BEGIN TRANSACTION 

		--DECLARE	@source_key SMALLINT =0 -- default to 0 for all sources
		--declare @load_all_periods_override BIT =0 -- If a 1 is provided it will update all periods of L-codes.
		DECLARE @accounting_period_for_load DATETIME=( SELECT TOP 1 current_partition_date FROM EDW_PREPROD.dbo.partition_manager)

		-- 2025-05-13 Vl.Savchuk: No updates allowed for historical data - all periods must be ignored
		--IF @load_all_periods_override=1
		--	BEGIN
		--		SET @accounting_period_for_load='1980-01-01'
		--	END		

		DECLARE @build_start_datetime DATETIME = ETL.build.GetCurrentBuildStartDateTime()
		DECLARE @builds_count INT = ETL.build.GetBuildsCountForPeriod(CAST(@accounting_period_for_load AS DATE))

--WITH  GENIUS_CONTRAS AS (
  SELECT   CONVERT (VARCHAR(10), s1.e5taqv) COLLATE Latin1_General_CI_AI AuditNumber ,
        CONVERT(VARCHAR(10), s2.e5taqv) COLLATE Latin1_General_CI_AI OriginalAuditNumber ,
        s1.E5PGTX TransactionDescription,
        s2.E5PGTX OriginalTransactionDescription,
        s1.e5tarn AS Rate ,
        s2.e5tarn AS OriginalRate ,
        CONVERT(VARCHAR(4),2000 + CONVERT(INT,SUBSTRING(s1.E5SQTX,2,2))) + '/'+ RIGHT(LTRIM(RTRIM(s1.E5SQTX)),2) AS Period,
        CONVERT(VARCHAR(4),2000 + CONVERT(INT,SUBSTRING(s2.E5SQTX,2,2))) + '/'+ RIGHT(LTRIM(RTRIM(s2.E5SQTX)),2) AS OriginalPeriod
		INTO #GENIUS_CONTRAS
FROM    SRC_GENIUS_DB.dbo.ZSE5DF00_StatisticsPosting s1
        INNER JOIN SRC_GENIUS_DB.dbo.ZSE5DF00_StatisticsPosting s2 ON s1.E5DEIS = s2.E5MINB
WHERE   1 = 1
        AND s1.E5PGTX = 'Create Contra' -- assume this covers reissues
        AND s1.E5SQTX <> s2.E5SQTX -- where periods are different

--)

		CREATE CLUSTERED INDEX PIndex
		ON #GENIUS_CONTRAS (AuditNumber)


-- Update Genius FWW flag 
IF @source_key IN( 2 ,0)   -- Run only for Genius
BEGIN 
UPDATE rsu  SET rsu.FairFax_Worldwide =f.FairFax_Worldwide
   FROM EDW_PREPROD.dbo.map_policy_direct pol
JOIN EDW_PREPROD.whsusr.RS_DIRECT_UNDERWRITING rsu 
    ON pol.BE_ID=rsu.DIRECT_MSTR_PLCY_OID
JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_LOB_EDW MapLob
    ON rsu.TRANSACTION_LOB_OID=maplob.BE_ID
JOIN SRC_GENIUS_DB.dbo.VW_FWW_Genius F
ON  F.Policy_nbr =pol.plcy_nbr   COLLATE Latin1_General_CI_AI  AND  rsu.AUDIT_NBR =CAST(f.Audit_nbr AS VARCHAR(20))      

WHERE  pol.policy_source ='Genius' AND rsu.source_key = 2
 AND RSU.accounting_period_date = @accounting_period_for_load
 AND (RSU.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(RSU.accounting_period_date, RSU.insert_datetime, @builds_count) = 1 )
END 

UPDATE RSU
SET L10= 
---SELECT  -- APE.BE_ID, MPD.MSTR_PLCY_CD , APE.SIF_OIF, MPD.RISK_LOC_ST_CD, mpd.INSRD_NAME, MTI.TRANSACTION_INSURER_CODE,
CASE 
	WHEN   MTI.TRANSACTION_INSURER_CODE='DNA' AND  mpd.RISK_LOC_CTRY_CD='CANAD' THEN  AM.ASLOBCode +  MPD.RISK_LOC_ST_CD COLLATE DATABASE_DEFAULT
	WHEN   MTI.TRANSACTION_INSURER_CODE IN ('AWAU','NUIC','DSI','DNA','VSIC','VCVCR','VCVES','VCVRE','VCVRM','AWRE','AWAU','GAIC','AWSIC') THEN  AM.ASLOBCode 
--	WHEN   MTI.TRANSACTION_INSURER_CODE IN ('AWRE','AWAU','GAIC') THEN  AM.ASLOBCode 
	WHEN   MTI.TRANSACTION_INSURER_CODE IN ('PRIC','CIC','CSIC') THEN  AM.ASLOBCode +  MPD.RISK_LOC_ST_CD COLLATE DATABASE_DEFAULT

	--WHEN   MTI.TRANSACTION_INSURER_CODE ='AWLB' THEN CASE ape.SIF_OIF WHEN 'SIF' THEN 'MYTF' WHEN 'OIF' THEN 'OFGTF' ELSE '' END 
	--WHEN   MTI.TRANSACTION_INSURER_CODE ='AWLB' THEN 'MIF' 
	WHEN   MTI.TRANSACTION_INSURER_CODE ='AWLB' THEN CASE WHEN APE.SIF_OIF ='RMF' THEN 'RMF' WHEN APE.SIF_OIF='ROF' THEN 'ROF'ELSE 'MIF' END

	--WHEN   MTI.TRANSACTION_INSURER_CODE IN ('AWSP')  THEN CASE ape.SIF_OIF WHEN 'SIF' THEN 'SGTF' WHEN 'OIF' THEN 'OFGTF' ELSE '' END 
	WHEN   MTI.TRANSACTION_INSURER_CODE IN ('AWSP')  THEN  ape.SIF_OIF

	WHEN   MTI.TRANSACTION_INSURER_CODE ='AWAS' THEN ''
	WHEN   MTI.TRANSACTION_INSURER_CODE ='AWAL'  THEN  MPD.UW__1
	WHEN   MTI.TRANSACTION_INSURER_CODE ='AWLL' AND  COALESCE(apae.AFFILIATE_BRANCH_CD, BR.TXN_BRCH_CD ) ='LLYMIA'  THEN  MPD.UW__1
	WHEN   MTI.TRANSACTION_INSURER_CODE ='AWLL' AND  COALESCE(apae.AFFILIATE_BRANCH_CD, BR.TXN_BRCH_CD ) ='SNGLYD'  AND ape.SIF_OIF='SIF' THEN MPD.UW__1 +'SGTF'  
	WHEN   MTI.TRANSACTION_INSURER_CODE ='AWLL' AND  COALESCE(apae.AFFILIATE_BRANCH_CD, BR.TXN_BRCH_CD ) ='SNGLYD'  AND ape.SIF_OIF='OIF' THEN MPD.UW__1 +'OFGTF'
	WHEN   MTI.TRANSACTION_INSURER_CODE ='AWLL' THEN MPD.UW__1
	WHEN   MTI.TRANSACTION_INSURER_CODE IS NULL AND  COALESCE(apae.AFFILIATE_BRANCH_CD, BR.TXN_BRCH_CD ) ='LLY'    THEN  MPD.UW__1
	ELSE  CASE WHEN DL1M.MBU IS NULL THEN 'ZZZ' ELSE '' END 
 END --AS l10

 +
				CASE
					WHEN MTI.TRANSACTION_INSURER_CODE IN ('AWLB') THEN CASE WHEN mpd.BRKR_CTRY = 'LABUAN' THEN 'L'
					                                                        WHEN mpd.BRKR_CTRY ='Malaysia' THEN 'M'
																			ELSE 'O'
																			END
					WHEN MTI.TRANSACTION_INSURER_CODE IN ('AWSP','AWLB') AND   mpd.RISK_LOC_CTRY_NAME IN ('BRUNEI', 'CAMBODIA', 'INDONESIA', 'LAOS', 'Malaysia','MYANMAR', 'PHILIPPINE ISLANDS', 'THAILAND', 'VIETNAM (NORTH)','VIETNAM','PHILIPPINES')  THEN 'A'
					WHEN MTI.TRANSACTION_INSURER_CODE IN ('AWSP')  AND    mpd.RISK_LOC_CTRY_NAME IN ('Singapore') THEN 'S'
					WHEN MTI.TRANSACTION_INSURER_CODE IN ('AWSP','AWLB') THEN 'O'
					ELSE ''
				END
				+
				CASE 
					WHEN MTI.TRANSACTION_INSURER_CODE IN ('AWSP','AWLB') THEN 
					sol.mas_CLASS
					ELSE ''
				END

 ,L01=ISNULL(DL1M.l1,'ZZZ')--, leg.mbu,LOB.TRANSACTION_LINE_OF_BUSIN,LOB.TRANSACTION_LOB_NAME 
 ,mbu=ISNULL(DL1M.MBU,'ZZZ')
 ,RPTCURR1_CD=ISNULL(DL1M.RPT_CURR_CODE_1,'ZZZ')
 ,RPTCURR1 = IIF(rsu.source_key IN (4,5,6,7,9,10,18) AND ISNULL(RSU.IS_PROCEDE,0)=0 ,RPTCURR1,CAST(  IIF (ORGCUR.ORIG_CURR_CD='USD',1, RTOCUSD.ExchangeRate) * ( 1/NULLIF(RT1.ExchangeRate,0)) AS FLOAT))
 --,REPCURR1 = CASE WHEN ORGCUR.ORIG_CURR_CD=LEG.RPT_CURR_CODE_1  COLLATE DATABASE_DEFAULT THEN 1/FINANCIALS_EXCHANGE_RATE else  1/RT1.ExchangeRate END 
 ,RPTCURR2_CD=ISNULL(DL1M.RPT_CURR_CODE_2,'ZZZ')
 ,RPTCURR2 = IIF(rsu.source_key IN (4,5,6,7,9,10,18),RPTCURR2,CAST(IIF (ORGCUR.ORIG_CURR_CD='USD',1, RTOCUSD.ExchangeRate) * (1/NULLIF(RT2.ExchangeRate,0)) AS FLOAT))
 --,RPTCURR2= CASE WHEN ORGCUR.ORIG_CURR_CD=LEG.RPT_CURR_CODE_2 COLLATE DATABASE_DEFAULT THEN 1/FINANCIALS_EXCHANGE_RATE else  1/RT2.ExchangeRate END 
 ,l02=ISNULL(DL2M.L2,'ZZZ')
 ,l03=ISNULL(DL3M.l3,'ZZZ')--,TXN_PROD_DEPT_CD, MPD.LOB_CD,
 ,l04= IIF(DL1M.MBU IS NULL,  'ZZZ' , DL4M.l4)    --YEAR(DT_LOSS_FROM) AccidentYear, ISNULL( LVL1_CAT_CD, LVL2_CAT_CD), CLM.CLAIM_SOURCE, 
 ,l06=ISNULL(D6.l6,'ZZZ') --,BR.TXN_BRCH_NAME,BR.TXN_BRCH_CD,CLM.CLAIM_SOURCE,
 ,l07=SOL.Fairfax_LOB_LCode+ ISNULL(PG.FairFaxAbbrv_Code,'ZZZ') COLLATE DATABASE_DEFAULT  
 --,GD1=IIF(ISNULL(is_procede,0)=1,'Procede',ISNULL(APE.POLICY_SOURCE,'ZZZ'))
 ,GD1=CASE WHEN APE.POLICY_SOURCE = 'Vault' AND ape.DR_SOURCE IS NULL THEN 'ONESHIELD'
 WHEN APE.POLICY_SOURCE = 'Vault' AND ape.DR_SOURCE='UNQORK' THEN 'UNQORK'
 WHEN APE.POLICY_SOURCE IN( 'PREMIUM','GENIUS') AND RSU.source_key = 17 THEN 'EBAO'
      ELSE 
        CASE WHEN MPD.MSTR_PLCY_CD = '-9999' THEN
          CASE WHEN RSU.source_key = 11 THEN 'WEBSURE'
          ELSE COALESCE(RSU.GD1, APE.POLICY_SOURCE, 'ZZZ')
       END
        ELSE ISNULL(APE.POLICY_SOURCE, 'ZZZ')
        END
      END
 ,GD8= CASE MTI.TRANSACTION_INSURER_CODE 
		 WHEN 'AWSP' THEN ISNULL(DG8M.[GD8-SG],'OTHERS') 
	     WHEN 'AWLB' THEN ISNULL(DG8M.[GD8-SG],'OTHERS')
		 WHEN 'AWAS' THEN ISNULL(DG8M.[GD8-HK],'OTHERS') 
		 ELSE ''
		END
 ,RPT_Rate_Period=  ISNULL(OriginalPeriod+'/01',  FORMAT( RSU.accounting_period_date , 'yyyy/MM/dd', 'en-US' ))
 ,ActuarialLOB= IIF (ISNULL(APE.AwwFlag,'N') <> 'Y', alm.actuariallob +IIF(MTI.TRANSACTION_INSURER_CODE='DNA' AND  mpd.RISK_LOC_CTRY_CD='CANAD','-CAN','')  COLLATE DATABASE_DEFAULT,RSU.ActuarialLOB COLLATE DATABASE_DEFAULT)
 --,GD1=IIF( CLM_TXN_HDR LIKE '%PROCEDE%','Procede',ISNULL(APE.POLICY_SOURCE,'ZZZ'))
 FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RSU (NOLOCK) 
 LEFT JOIN EDW_PREPROD.dbo.MAP_PARTICIPANT_EDW MPE ON RSU.PART_OID = MPE.BE_ID AND MPE.END_DATE = '12/31/9999'
 LEFT JOIN  [MDS].[mdm].[Participant] P ON P.code=MPE.PART_CD COLLATE DATABASE_DEFAULT
LEFT JOIN [MDS].[mdm].Participant_Groups PG ON P.[Participant Group_ID]=PG.ID
 LEFT JOIN EDW_PREPROD..solvency_II_regulatory_lookup SOL ON SOL.solvency_II_regulatory_key=RSU.solvency_II_regulatory_key
LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ORGCUR ON ORGCUR.BE_ID = RSU.ORIG_ORIG_CURR_OID
LEFT JOIN  [EDW_PREPROD]..MAP_TRANSACTION_INSURER_EDW MTI ON RSU.TRANSACTION_INSURER_OID= MTI.BE_ID AND MTI.END_DATE='9999-12-31'
LEFT JOIN EDW_PREPROD..MAP_TRANSACTION_ASLOB_EDW ASLOB ON RSU.TRANSACTION_ASLOB_OID=ASLOB.BE_ID AND ASLOB.END_DATE='9999-12-31'
LEFT OUTER JOIN DM_DataStandard.[SunGL].[ASLOBMap] AM ON AM.EdwASLOBCode=ASLOB.TRANSACTION_ASLOB_CODE COLLATE DATABASE_DEFAULT
LEFT JOIN EDW_PREPROD..MAP_TRX_BRCH  BR ON RSU.TXN_BRCH_OID=br.BE_ID AND BR.END_DATE='9999-12-31'
LEFT JOIN EDW_PREPROD..MAP_TRANSACTION_LOB_EDW LOB ON RSU.TRANSACTION_LOB_OID = LOB.BE_ID AND LOB.END_DATE='9999-12-31'
LEFT JOIN EDW_PREPROD..MAP_CLM_EDW CLM ON RSU.CLM_SECT_OID=CLM.BE_ID --AND CLM.END_DATE='9999-12-31'
LEFT JOIN EDW_PREPROD..MAP_POLICY_DIRECT MPD ON MPD.BE_ID=RSU.DIRECT_MSTR_PLCY_OID --AND MPD.END_DATE='9999-12-31'
LEFT OUTER JOIN EDW_PREPROD.cognos.att_brkr ABE ON ABE.old_be_id=MPD.BRKR AND ABE.end_date = '9999-12-31 00:00:00.000'
LEFT OUTER JOIN  EDW_PREPROD.dbo.MAP_AAO_BROKER_TYPE MAB  ON MAB.CompanyCode = ABE.BRKR_CD COLLATE DATABASE_DEFAULT
LEFT OUTER JOIN  DM_DataStandard..DirectGD8Mapping DG8M  ON MAB.BrokerTypeCode = DG8M.Broker_Type_Code AND ISNULL(ABE.[role],'')=ISNULL(NULLIF(DG8M.PartyRole,''),ISNULL(abe.[role],'')) COLLATE DATABASE_DEFAULT
LEFT JOIN EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW APAE ON APAE.PLCY_NBR= MPD.PLCY_NBR
OUTER APPLY (SELECT TOP 1 * FROM  DM_DataStandard.dbo.DirectL1Mapping DL1M WHERE 1=1
AND ISNULL(NULLIF(CAST(DL1M.LegalEntityCode  AS VARCHAR(100)),'%') ,ISNULL(MTI.TRANSACTION_INSURER_CODE,'')) = ISNULL(MTI.TRANSACTION_INSURER_CODE,'')  
AND ISNULL(NULLIF(CAST(DL1M.BranchCode       AS VARCHAR(100)),'%') ,ISNULL(  COALESCE(apae.AFFILIATE_BRANCH_CD, BR.TXN_BRCH_CD )        ,''))		 = ISNULL(COALESCE(apae.AFFILIATE_BRANCH_CD, BR.TXN_BRCH_CD )     ,'')
AND ISNULL(NULLIF(CAST(DL1M.RISK_LOC_CTRY_CD AS VARCHAR(100)),'%') ,ISNULL(mpd.RISK_LOC_CTRY_CD,'') )	     = ISNULL(mpd.RISK_LOC_CTRY_CD,'') 										
  ORDER BY Priority_Key DESC  ) DL1M
LEFT JOIN DM_DataStandard.dbo.DirectL6Mapping D6 ON BR.TXN_BRCH_CD = D6.branchcode
LEFT JOIN EDW_PREPROD..ATT_PLCY_EDW APE ON APE.MSTR_PLCY_CD=MPD.MSTR_PLCY_CD   AND APE.END_DATE='9999-12-31'
LEFT JOIN #GENIUS_CONTRAS  GC ON RSU.AUDIT_NBR=GC.AuditNumber AND ape.POLICY_SOURCE='Genius'
OUTER APPLY (SELECT TOP 1 * FROM DM_DataStandard.dbo.DirectL2Mapping DL2M WHERE 1=1
AND ISNULL(NULLIF(CAST(DL2M.BranchCode       AS VARCHAR(100)),'%') ,ISNULL( BR.TXN_BRCH_CD ,''))				 = ISNULL( BR.TXN_BRCH_CD ,'')
AND ISNULL(NULLIF(CAST(DL2M.awwflag       AS VARCHAR(100)),'%') ,ISNULL(APE.AwwFlag,''))				 = ISNULL(APE.AwwFlag,'')
AND ISNULL(NULLIF(CAST(DL2M.ASSMD_DIRECT_CD  AS VARCHAR(100)),'%') ,ISNULL(MPD.ASSMD_DIRECT_CD,''))				 = ISNULL(MPD.ASSMD_DIRECT_CD,'')
AND ISNULL(NULLIF(CAST(DL2M.prod_dept_cd   AS VARCHAR(100)),'%') ,ISNULL( RSU.TXN_PROD_DEPT_CD,''))				 = ISNULL( RSU.TXN_PROD_DEPT_CD ,'')
AND ISNULL(NULLIF(CAST(DL2M.fwwflag   AS VARCHAR(100)),'%') ,ISNULL( LEFT(RSU.FairFax_Worldwide,1),''))				 = ISNULL( IIF(LEFT(RSU.FairFax_Worldwide,1) ='S' AND RSU.REINSDESIGNATIONCODE1<>'RD104','S',IIF(LEFT(RSU.FairFax_Worldwide,1) IN ('S','P'),'P','')),'') 
AND ISNULL(NULLIF(CAST(DL2M.RD1   AS VARCHAR(100)),'%') ,ISNULL(IIF((RSU.REINSDESIGNATIONCODE1='RD104' AND RSU.FairFax_Worldwide IS Not NULL ),'','Y'),''))				 =  ISNULL(IIF((RSU.REINSDESIGNATIONCODE1='RD104' AND RSU.FairFax_Worldwide IS Not NULL ),'','Y'),'') COLLATE DATABASE_DEFAULT
  ORDER BY Priority_Key DESC) DL2M
LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES RTOCUSD ON RTOCUSD.ISOCode COLLATE DATABASE_DEFAULT=ORGCUR.ORIG_CURR_CD  AND RTOCUSD.JoinMonth= COALESCE( GC.OriginalPeriod, FORMAT(RSU.accounting_period_date, 'yyyy/MM', 'en-US' ))
LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES RT1 ON RT1.ISOCode COLLATE DATABASE_DEFAULT=DL1M.RPT_CURR_CODE_1  AND RT1.JoinMonth= COALESCE( GC.OriginalPeriod,FORMAT( RSU.accounting_period_date, 'yyyy/MM', 'en-US' ))
LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES RT2 ON RT2.ISOCode COLLATE DATABASE_DEFAULT=DL1M.RPT_CURR_CODE_2  AND RT2.JoinMonth= COALESCE( GC.OriginalPeriod,FORMAT( RSU.accounting_period_date, 'yyyy/MM', 'en-US' ))   
OUTER APPLY (SELECT TOP 1 * FROM  DM_DataStandard.dbo.DirectL3Mapping DL3M WHERE 1=1
AND ISNULL(NULLIF(CAST( DL3M.prod_dept_cd   AS VARCHAR(100)),'%') ,COALESCE(  iif(CLM.BE_ID is null, RSU.TXN_PROD_DEPT_CD,mpd.PLCY_PROD_DEPT_CD ),mpd.PLCY_PROD_DEPT_CD,''))				 = COALESCE(  iif(CLM.BE_ID is null, RSU.TXN_PROD_DEPT_CD,mpd.PLCY_PROD_DEPT_CD
 ),mpd.PLCY_PROD_DEPT_CD,'')
AND ISNULL(NULLIF(CAST(DL3M.lob_cd AS VARCHAR(100)),'%'),ISNULL(lob.TRANSACTION_LINE_OF_BUSIN,''))= ISNULL(lob.TRANSACTION_LINE_OF_BUSIN,'') 
AND ISNULL(NULLIF(CAST(DL3M.legalentitycode AS VARCHAR(100)),'%'),COALESCE(MTI.TRANSACTION_INSURER_CODE COLLATE DATABASE_DEFAULT, mpd.INSRD_CD,'')  )=COALESCE(MTI.TRANSACTION_INSURER_CODE COLLATE DATABASE_DEFAULT, mpd.INSRD_CD,'') 
AND ISNULL(NULLIF(CAST(DL3M.BranchCode       AS VARCHAR(100)),'%') ,ISNULL( BR.TXN_BRCH_CD ,''))				 = ISNULL(BR.TXN_BRCH_CD,'')
AND ISNULL(NULLIF(CAST(DL3M.BusinessType  AS VARCHAR(100)),'%') ,ISNULL(IIF( ape.POLICY_SOURCE='DRAGON', RSU.BUSINESSTYPECODE, APE.US_BUSINESS_TYPE_FLAG),'')) = ISNULL(IIF( ape.POLICY_SOURCE='DRAGON', RSU.BUSINESSTYPECODE, APE.US_BUSINESS_TYPE_FLAG),'')  

ORDER BY Priority_Key DESC  )  DL3M
OUTER APPLY (SELECT TOP 1 * FROM  DM_DataStandard.dbo.L4Mapping DL4M WHERE  ISNULL(NULLIF(DL4M.accidentyear,'%'),ISNULL(YEAR(DT_LOSS_FROM),'') ) = ISNULL(YEAR(DT_LOSS_FROM),'')
																		AND ISNULL(NULLIF(CAST(DL4M.cat_key AS VARCHAR(100)),'%'),coalesce(NULLIF(LVL1_CAT_CD,'-9999'), NULLIF(LVL2_CAT_CD,'-9999'),'') ) = coalesce(NULLIF(LVL1_CAT_CD,'-9999'), NULLIF(LVL2_CAT_CD,'-9999'),'')
																		AND ISNULL(NULLIF(CAST(DL4M.Source_System AS VARCHAR(100)),'%'),ISNULL(APE.POLICY_SOURCE,''))= ISNULL(APE.POLICY_SOURCE,'')																	
  ORDER BY Priority_Key DESC  ) DL4M

OUTER APPLY (SELECT TOP 1 * FROM  DM_DataStandard.dbo.ActuarialLobMap ALM WHERE  ISNULL(NULLIF(alm.L01,'%'),ISNULL(DL1M.l1,'ZZZ' )) = ISNULL(DL1M.l1,'ZZZ' ) collate database_default
																			and  isnull(NULLIF(ALM.L03,'%'),ISNULL(DL3M.l3,'ZZZ'))  = isnull(DL3M.l3,'ZZZ') collate database_default
																			and  isnull(NULLIF(ALM.l06,'%'),ISNULL(D6.l6,'ZZZ'))    = isnull(D6.l6,'ZZZ') collate database_default
																			and  isnull(NULLIF(ALM.FINPRODGROUP,'%'),ISNULL(rsu.FINPRODGROUP,''))    = isnull(rsu.FINPRODGROUP,'') collate database_default
																			and  isnull(NULLIF(ALM.TransactionBranchCode,'%'),ISNULL(br.TXN_BRCH_CD,''))    = isnull(br.TXN_BRCH_CD,'') collate database_default
																			and  isnull(NULLIF(ALM.lob_cd,'%'),ISNULL(lob.TRANSACTION_LINE_OF_BUSIN,''))    = isnull(lob.TRANSACTION_LINE_OF_BUSIN,'') collate database_default
																			and  isnull(NULLIF(ALM.PolicyCoverageType,'%'),ISNULL(mpd.PLCY_COV_TYPE_CD,''))    = isnull(mpd.PLCY_COV_TYPE_CD,'') collate database_default
																			and  isnull(NULLIF(ALM.source_key,-1),ISNULL(rsu.source_key,0))    =ISNULL(rsu.source_key,0)
																			
  ORDER BY ALM.ActuarialLobMapId DESC  ) ALM
WHERE RSU.accounting_period_date = @accounting_period_for_load
AND (RSU.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(RSU.accounting_period_date, RSU.insert_datetime, @builds_count) = 1 )
-- rdc.source_key='9'
-- if source_key is default, select all sources, if not select just specified source key
AND EXISTS ( SELECT 1 FROM insight.dbo.sources ISB 
	 WHERE ISNULL(RSU.source_KEY,0) =  IIF(@source_key=0,ISNULL(RSU.source_key,0),@source_key)
	 AND ISNULL(RSU.source_key,0) =  IIF(  NULLIF(RSU.source_key,0) IS NULL,0,isb.source_key)
	 -- 09/23/2021 exclude Minimum Ceded Net Premium
	 AND ISB.source_name <> 'MINIMUM CEDED NET PREMIUM')
 --Exclude reversal records
AND NOT EXISTS (SELECT 1 FROM EDW_PREPROD.edw2.audit_numbers_to_reverse AS anr  
                         WHERE '-'+anr.edw_audit_number =  RSU.AUDIT_NBR 
						 AND anr.source_key = RSU.source_key 
						 AND anr.reversal_new_flag = 'reversal' 
						 AND anr.fact_type = 'premium')

/*
 			update 
                   RSU
            SET
                    ActuarialLOB=isnull(act_lob.actuarialLOB,'Uncoded')
            FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RSU (NOLOCK) 
			LEFT JOIN EDW_PREPROD..MAP_POLICY_DIRECT pol ON pol.BE_ID=RSU.DIRECT_MSTR_PLCY_OID 
			left join edw_preprod.dbo.att_plcy_edw att_plcy on att_plcy.mstr_plcy_cd=pol.mstr_plcy_cd
			left outer join  EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW Aff on att_plcy.PLCY_NBR=aff.plcy_nbr 
			left outer join (SELECT * FROM edw_staging.dbo.stg_cbe_policy_act_lob WHERE ISNULL(MasterAffiliateFlag,'') in ('M','A','S'))act_lob 
                   on  pol.branch_cd=act_lob.BranchCode collate database_default
                   and pol.insrd_cd=act_lob.InsurerCode collate database_default 
                   and pol.PLCY_PROD_GRP_NAME=act_lob.ProductGroupName collate database_default
                   and pol.PLCY_PROD_DEPT_NAME=act_lob.ProductDepartmentName collate database_default
                   and pol.PLCY_PROD_SECT_NAME=act_lob.SectionName collate database_default
                   and pol.PLCY_COV_TYPE_NAME=act_lob.PolicyCoverageType collate database_default 
                   and ISNULL(att_plcy.masteraffiliateflag,'-9999')=ISNULL(act_lob.MasterAffiliateFlag,'-9999') collate database_default
                   and ISNULL(aff.affiliate_branch_cd,'Uncoded')=ISNULL(act_lob.affiliate_branch_cd,'Uncoded') collate database_default
            where RSU.accounting_period_date >= @accounting_period_for_load
			 -- if source_key is default, select all sources, if not select just specified source key
			AND EXISTS ( SELECT 1 FROM insight.dbo.sources ISB 
				 WHERE ISNULL(RSU.source_KEY,0) =  IIF(@source_key=0,ISNULL(RSU.source_key,0),@source_key)
				 AND ISNULL(RSU.source_key,0) =  IIF(  NULLIF(RSU.source_key,0) IS NULL,0,isb.source_key)
				 -- 09/23/2021 exclude Minimum Ceded Net Premium
				 AND ISB.source_name <> 'MINIMUM CEDED NET PREMIUM')
            AND isnull(pol.PLCY_PROD_SECT_NAME,'') <> 'Not classified at this level' and isnull(att_plcy.AwwFlag,'N')='Y'

 			update 
                   RSU
            SET
                    ActuarialLOB=isnull(act_lob.actuarialLOB,'Uncoded')
            FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RSU (NOLOCK) 
			left JOIN EDW_PREPROD..MAP_POLICY_DIRECT pol ON pol.BE_ID=RSU.DIRECT_MSTR_PLCY_OID 
			left join edw_preprod.dbo.att_plcy_edw att_plcy on att_plcy.mstr_plcy_cd=pol.mstr_plcy_cd
			left outer join  EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW Aff on  att_plcy.PLCY_NBR=aff.plcy_nbr left outer join
            (SELECT * FROM edw_staging.dbo.stg_cbe_policy_act_lob WHERE ISNULL(MasterAffiliateFlag,'') in ('M','A','S') AND ISNULL(CanadaFlag,'N')='Y')act_lob 
                   on  pol.branch_cd=act_lob.BranchCode collate database_default
                   and pol.insrd_cd=act_lob.InsurerCode collate database_default 
                   and pol.PLCY_PROD_GRP_NAME=act_lob.ProductGroupName collate database_default
                   and pol.PLCY_PROD_DEPT_NAME=act_lob.ProductDepartmentName collate database_default
                   and pol.PLCY_PROD_SECT_NAME=act_lob.SectionName collate database_default
                   and pol.PLCY_COV_TYPE_NAME=act_lob.PolicyCoverageType collate database_default 
                   and ISNULL(att_plcy.masteraffiliateflag,'-9999')=ISNULL(act_lob.MasterAffiliateFlag,'-9999') collate database_default
                   and ISNULL(aff.affiliate_branch_cd,'Uncoded')=ISNULL(act_lob.affiliate_branch_cd,'Uncoded') collate database_default
                   AND CASE WHEN pol.RISK_LOC_CTRY_NAME='CANADA' THEN 'Y' ELSE 'N' END = CASE WHEN act_lob.CanadaFlag='Y' THEN 'Y' ELSE 'N' END
            where RSU.accounting_period_date >= @accounting_period_for_load
			 -- if source_key is default, select all sources, if not select just specified source key
			AND EXISTS ( SELECT 1 FROM insight.dbo.sources ISB 
				 WHERE ISNULL(RSU.source_KEY,0) =  IIF(@source_key=0,ISNULL(RSU.source_key,0),@source_key)
				 AND ISNULL(RSU.source_key,0) =  IIF(  NULLIF(RSU.source_key,0) IS NULL,0,isb.source_key)
				 -- 09/23/2021 exclude Minimum Ceded Net Premium
				 AND ISB.source_name <> 'MINIMUM CEDED NET PREMIUM')
            AND isnull(pol.PLCY_PROD_SECT_NAME,'') <> 'Not classified at this level' and isnull(att_plcy.AwwFlag,'N')='Y'
            AND isnull(Pol.RISK_LOC_CTRY_NAME,'')='CANADA' AND isnull(Pol.INSRD_CD,'')='DNA'
			*/

-- update rptcurr for procede rows on FGEN
IF @source_key in (0,9,10)
BEGIN
update CRSU
set CRSU.RPTCURR1=rsu.RPTCURR1
,crsu.RPTCURR2=RSU.RPTCURR2
from EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RSU
INNER join EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ORGCUR on ORGCUR.BE_ID = RSU.ORIG_ORIG_CURR_OID
INNER join [src_procede_db].[dbo].[V_Procede_RI_Premium_TRX] V on v.TransactionID=replace(RSU.AUDIT_NBR,'.','') collate database_default
INNER join EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING CRSU on Crsu.AUDIT_NBR=V.AUDIT_NBR collate database_default
where CRSU.accounting_period_date = @accounting_period_for_load
AND (CRSU.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(CRSU.accounting_period_date, CRSU.insert_datetime, @builds_count) = 1 )
and CRSU.source_key in (9,10)
and RSU.source_KEY  in (9,10)
and CRSU.is_procede=1
-- if source_key is default, select all sources, if not select just specified source key
AND EXISTS ( SELECT 1 FROM insight.dbo.sources ISB 
	 WHERE ISNULL(CRSU.source_KEY,0) =  IIF(@source_key=0,ISNULL(CRSU.source_key,0),@source_key)
	 AND ISNULL(CRSU.source_key,0) =  IIF(  NULLIF(CRSU.source_key,0) IS NULL,0,isb.source_key)
	 -- 09/23/2021 exclude Minimum Ceded Net Premium
	AND ISB.source_name <> 'MINIMUM CEDED NET PREMIUM')
END


 --- update trade credit aslob to 280 for USC 
 UPDATE RSU SET TRANSACTION_ASLOB_OID='109023047',L10='280'
 from EDW_PREPROD.whsusr.RS_DIRECT_UNDERWRITING RSU
 WHERE RSU.accounting_period_date = @accounting_period_for_load
	AND (RSU.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(RSU.accounting_period_date, RSU.insert_datetime, @builds_count) = 1 )
	-- if source_key is default, select all sources, if not select just specified source key
	AND EXISTS ( SELECT 1 FROM insight.dbo.sources ISB 
		WHERE ISNULL(RSU.source_KEY,0) =  IIF(@source_key=0,ISNULL(RSU.source_key,0),@source_key)
		AND ISNULL(RSU.source_key,0) =  IIF(  NULLIF(RSU.source_key,0) IS NULL,0,isb.source_key)
		-- 09/23/2021 exclude Minimum Ceded Net Premium
		AND ISB.source_name <> 'MINIMUM CEDED NET PREMIUM')
 AND mbu='USC' and l03 in ('CCM0101','CCM0103')
 AND TRANSACTION_ASLOB_OID='42668115'

DROP TABLE #GENIUS_CONTRAS

-- EUC Sol2 L10 update -- Gray E. Feb 5th, 2018
UPDATE 
	rsu 
SET 
	L10=ISNULL(NULLIF(CAST(Sol2Map.[EUC L10 Coding] AS VARCHAR(5)),''),'ZZZ')
FROM
	EDW_PREPROD.whsusr.RS_DIRECT_UNDERWRITING rsu
	LEFT JOIN EDW_PREPROD.dbo.solvency_II_regulatory_lookup sol2Lookup
		ON rsu.solvency_II_regulatory_key=sol2Lookup.solvency_II_regulatory_key
	LEFT JOIN  mds.mdm.Solvency_Class Sol2Map 
		ON sol2Lookup.[EIOPA_(AWAC_Europe_-_Solvency_II_Lines_of_business)]=Sol2Map.[Eiopa Line of Business] COLLATE DATABASE_DEFAULT AND Sol2Map.VersionFlag='Current'
 WHERE rsu.accounting_period_date = @accounting_period_for_load
	AND (rsu.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rsu.accounting_period_date, rsu.insert_datetime, @builds_count) = 1 )
	-- if source_key is default, select all sources, if not select just specified source key
	AND EXISTS ( SELECT 1 FROM insight.dbo.sources ISB 
		WHERE ISNULL(rsu.source_KEY,0) =  IIF(@source_key=0,ISNULL(rsu.source_key,0),@source_key)
		AND ISNULL(rsu.source_key,0) =  IIF(  NULLIF(rsu.source_key,0) IS NULL,0,isb.source_key)
		-- 09/23/2021 exclude Minimum Ceded Net Premium
		AND ISB.source_name <> 'MINIMUM CEDED NET PREMIUM')
	AND rsu.MBU='EUC'


UPDATE RDU
SET L04  = YEAR(accounting_period_date)
FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RDU
INNER JOIN EDW_PREPROD.DBO.MAP_REVENUE_CODE RC ON RC.BE_ID = RDU.REV_CD_OID
WHERE RDU.accounting_period_date = @accounting_period_for_load
	AND (RDU.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(RDU.accounting_period_date, RDU.insert_datetime, @builds_count) = 1 )
	-- if source_key is default, select all sources, if not select just specified source key
	AND EXISTS ( SELECT 1 FROM insight.dbo.sources ISB 
		WHERE ISNULL(RDU.source_KEY,0) =  IIF(@source_key=0,ISNULL(RDU.source_key,0),@source_key)
		AND ISNULL(RDU.source_key,0) =  IIF(  NULLIF(RDU.source_key,0) IS NULL,0,isb.source_key)
		-- 09/23/2021 exclude Minimum Ceded Net Premium
		AND ISB.source_name <> 'MINIMUM CEDED NET PREMIUM')
AND RC.REV_CD_CD IN ('TPA')
AND RC.End_Date ='9999-12-31 00:00:00.000'


--To Set GST Rows for only singapore as NULL

IF @source_key IN (0,5)
BEGIN
	UPDATE RDU
	SET RDU.L03  = NULL
	FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING  RDU 
	INNER JOIN EDW_PREPROD.DBO.MAP_REVENUE_CODE_EDW RC
			ON RC.BE_ID = RDU.REV_CD_OID
	WHERE  RC.REV_CD_CD IN ('GSA','GBD')
	AND RC.End_Date		='9999-12-31 00:00:00.000'
	AND RDU.source_key	= 5
	AND RDU.accounting_period_date = @accounting_period_for_load
	AND (RDU.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(RDU.accounting_period_date, RDU.insert_datetime, @builds_count) = 1 )
	AND RDU.L03 = 'ZZZ'
END

--To Set GST Rows for only singapore as NULL

-- Update L07 code for direct -transactions for dragon assumed business for Crum and Forster
IF @source_key IN (0,3)
BEGIN
	UPDATE RDU
	SET L07 = REPLACE(L07, 'ZZZ', 'CNF')
	FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING  RDU 
		INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT pol ON RDU.DIRECT_MSTR_PLCY_OID = pol.BE_ID
		INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW ATT_PLCY ON POL.MSTR_PLCY_CD = ATT_PLCY.MSTR_PLCY_CD AND ATT_PLCY.END_DATE = '12/31/9999'
	WHERE RDU.source_key = 3
	and RDU.accounting_period_date = @accounting_period_for_load
	AND (RDU.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(RDU.accounting_period_date, RDU.insert_datetime, @builds_count) = 1 )
	and RDU.ceded_mstr_plcy_oid = '9033237'
	AND ATT_PLCY.CEDENT_CARRIER = 'United States Fire Insurance Company'
END

-- Update L10 codes for L01 = AOZ (premium.map_L10)
	UPDATE rdu
	SET L10 = ISNULL(lkp.L10, 'zzz') 
	FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING  rdu
	JOIN EDW_PREPROD..MAP_POLICY_DIRECT mpd ON rdu.DIRECT_MSTR_PLCY_OID = mpd.BE_ID
	LEFT JOIN DM_DataStandard.premium.map_L10 lkp ON  rdu.l01 = lkp.l01 AND rdu.l02 = lkp.l02 AND rdu.l03 = lkp.L03 
			AND COALESCE(NULLIF(mpd.LOB_NAME,'Not classified at this level'),mpd.PLCY_LOB_NAME) COLLATE DATABASE_DEFAULT = lkp.LOB_NAME
	WHERE rdu.accounting_period_date = @accounting_period_for_load 
	AND (RDU.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(RDU.accounting_period_date, RDU.insert_datetime, @builds_count) = 1 )
	AND rdu.L01 = 'AOZ'

IF @source_key in (0,16)
BEGIN
UPDATE RSU
SET RPTCURR1_CD = ISNULL(DL1M.RPT_CURR_CODE_1, 'ZZZ'),
    RPTCURR1 = ISNULL(
                         CAST(IIF(ORGCUR.ORIG_CURR_CD = 'USD', 1, RTOCUSD.ExchangeRate)
                              * (1 / NULLIF(RT1.ExchangeRate, 0)) AS FLOAT),
                         0
                     )
FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RSU (NOLOCK)
    LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ORGCUR
        ON ORGCUR.BE_ID = RSU.ORIG_ORIG_CURR_OID
    LEFT JOIN [EDW_PREPROD]..MAP_TRANSACTION_INSURER_EDW MTI
        ON RSU.TRANSACTION_INSURER_OID = MTI.BE_ID
           AND MTI.END_DATE = '9999-12-31'
    LEFT JOIN EDW_PREPROD..MAP_TRX_BRCH BR
        ON RSU.TXN_BRCH_OID = BR.BE_ID
           AND BR.END_DATE = '9999-12-31'
    LEFT JOIN EDW_PREPROD..MAP_POLICY_DIRECT MPD
        ON MPD.BE_ID = RSU.DIRECT_MSTR_PLCY_OID  
    OUTER APPLY
(
    SELECT TOP 1 *
    FROM DM_DataStandard.dbo.DirectL1Mapping DL1M
    WHERE 1 = 1
          AND ISNULL(NULLIF(CAST(DL1M.LegalEntityCode AS VARCHAR(100)), '%'), ISNULL(MTI.TRANSACTION_INSURER_CODE, '')) = ISNULL( MTI.TRANSACTION_INSURER_CODE,'')
            AND DL1M.MBU = RSU.MBU 
    ORDER BY Priority_Key DESC
) DL1M
    LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES RTOCUSD
        ON RTOCUSD.ISOCode COLLATE DATABASE_DEFAULT = ORGCUR.ORIG_CURR_CD
           AND RTOCUSD.JoinMonth = FORMAT(RSU.accounting_period_date, 'yyyy/MM', 'en-US')
    LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES RT1
        ON RT1.ISOCode COLLATE DATABASE_DEFAULT = DL1M.RPT_CURR_CODE_1
           AND RT1.JoinMonth = FORMAT(RSU.accounting_period_date, 'yyyy/MM', 'en-US') 
WHERE RSU.is_procede = 1
      AND RSU.source_key = 16
      AND RSU.AUDIT_NBR LIKE 'PR-MINPRM%'
      AND RSU.accounting_period_date = @accounting_period_for_load 
	  AND (RSU.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(RSU.accounting_period_date, RSU.insert_datetime, @builds_count) = 1 )
      AND RSU.RPTCURR1 IS NULL;
END

-- HK Mortgage Insurance Novation pre-acquisition update
IF @source_key IN (0,7)
	BEGIN
		UPDATE rsdu
		SET mbu	= 'AHC'
			,l01 = 'AHC'
			,l03 = 'CMO0101'
			,l07 = '404ZZZ'
		FROM WHSUSR.RS_DIRECT_UNDERWRITING rsdu
		JOIN EDW_PREPROD..ATT_TXN_TYPE_EDW tt ON rsdu.TXN_TYPE_OID = tt.BE_ID
		WHERE rsdu.source_key = 7
		AND rsdu.accounting_period_date = @accounting_period_for_load 
		AND (rsdu.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rsdu.accounting_period_date, rsdu.insert_datetime, @builds_count) = 1 )
		AND tt.TXN_TYPE_CD = 'prm_hk_novation'
	END 

		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                         @vn_max_event_id)
                                         
		SELECT @vdt_data_datetime = (SELECT sql_date FROM etl.dbo.DAY WHERE today = 1)    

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

