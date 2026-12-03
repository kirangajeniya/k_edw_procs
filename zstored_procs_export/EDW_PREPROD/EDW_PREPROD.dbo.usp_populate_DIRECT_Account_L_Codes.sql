-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_populate_DIRECT_Account_L_Codes



CREATE PROCEDURE [dbo].[usp_populate_DIRECT_Account_L_Codes]
	@source_key SMALLINT =0, -- default to 0 for all sources
	@load_all_periods_override BIT =0 -- If a 1 is provided it will update all periods of L-codes.
AS 

	/*****************************************************************************
	**		Name:	dbo.usp_populate_Direct_L_Codes
	**		Desc:	
	**		Tables:  
	**			dbo.tablename
	**	 			describe why tables is used
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		2/4/2015	Max Gluzman		Initial Version
	**		2/16/2018	Russell Ines	Added logic for SD-26025 - changing the branch code without affecting the L01 code
	**		2/26/2018	Russell Ines	Reversal of SD-26025
			2018-02-05	Gray Eastaugh	Update to include logic for EUC L10 for Sol2 (Padraig)
			2019-04-02  Punna Reddy     L10 Update for Takaful changes LABAUN business
			2020-04-14  Punna Reddy     L10 Update for LABAUN rqgulatory based on BRKR Country
			2020-05-11  Kanagavel A     To update existing value for rptcurr1 if procede is 0
			2020-05-22  Kanagavel A     To update L03 values as NULL which is set as default for premium 
			2020-08-21  Sekhar Mandava  Filter FWW related L02  
			2021-08-24  Tom Pickrell    Optimize to filter all updates on source key when one is supplied
			2021-09-16  Punna Reddy     To update  Premium Cash data (non policy) L10 values   by including ac_year = 0 cases 
			2021-09-29  Punna Reddy     To Exclude Premium Sources from Default Run, when @source_key=0 is run
			2022-12-14  Tom Pickrell	Update L07 code for direct transactions for dragon assumed business for Crum and Forster, change ZZZ to CNF
			2024-01-23  Pratik Agrawal	Added statement to update L07 code in table EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT as part of SF-62
			2024-06-03  Pratik Agrawal	Added update statement for L10 code in table EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT as part of SF-158
			2024-08-05  Kanagavel A		Include cash L10 logic for genius singapore			
			2024-09-24	Colin Daley		Adding L10 update for Premium AU
			2024-10-01  Punna Reddy     CDP-772 add eBao Cash L10 & RPTCURR logic
			2025-05-09	Vl.Savchuk		DENG-59 Updating of RS_DIRECT_* records created by current build only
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
        @vs_object_name VARCHAR(50),
        @REINSDESIGNATIONCODE1 varchar(10),
		@FFWWcode varchar(10)
    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP
    SET @REINSDESIGNATIONCODE1 = Null  
    Set @FFWWcode = null 
    BEGIN TRY 

        BEGIN TRANSACTION 

		DECLARE @accounting_period_for_load DATETIME=( SELECT TOP 1 current_partition_date FROM EDW_PREPROD.dbo.partition_manager)
	    DECLARE @build_start_datetime DATETIME = ETL.build.GetCurrentBuildStartDateTime()
		
		-- 2025-05-13 Vl.Savchuk: No updates allowed for historical data - all periods must be ignored
		--IF @load_all_periods_override=1
		--	BEGIN
		--		SET @accounting_period_for_load='1980-01-01'
		--	END		

		DECLARE @builds_count INT = ETL.build.GetBuildsCountForPeriod(CAST(@accounting_period_for_load AS DATE))
		
  --WITH  GENIUS_CONTRAS AS (
  SELECT  CONVERT (VARCHAR(10), s1.e5taqv) COLLATE Latin1_General_CI_AI AuditNumber ,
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

		CREATE clustered INDEX PIndex
		ON #GENIUS_CONTRAS (AuditNumber)

		SELECT  ATC.BE_ID , BRM.SUNBranch INTO #BRM FROM  EDW_PREPROD.dbo.MAP_ACCT_MSTR_EDW ATC
		LEFT JOIN EDW_Staging.dbo.[_USBranchMappings]  BRM ON BRM.Branch COLLATE DATABASE_DEFAULT=ATC.ACCT_BRCH_CD COLLATE DATABASE_DEFAULT

		CREATE clustered INDEX PIndex
		ON #BRM (BE_ID)

--l10

--For ASP,  HSBC SING $ SIF (new GL code: 10704) will be coded as SGTF, the rest will be OFGTF
--For ALB, all will be MYTF


UPDATE  EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT
SET
 L10= 
--SELECT  -- APE.BE_ID, MPD.MSTR_PLCY_CD , APE.SIF_OIF, MPD.RISK_LOC_ST_CD, mpd.INSRD_NAME, MTI.TRANSACTION_INSURER_CODE,
CASE 
	WHEN    MTI.TRANSACTION_INSURER_CODE='DNA' AND  mpd.RISK_LOC_CTRY_CD='CANAD' THEN  ISNULL(AM.ASLOBCode,'') +  ISNULL(MPD.RISK_LOC_ST_CD,'') COLLATE DATABASE_DEFAULT
	WHEN    MTI.TRANSACTION_INSURER_CODE IN ('AWAU','NUIC','DSI','DNA','VSIC','VCVCR','VCVES','VCVRE','VCVRM','AWRE','AWAU','GAIC') THEN  ISNULL(AM.ASLOBCode,'')
	WHEN    MTI.TRANSACTION_INSURER_CODE IN ('PRIC','CIC','CSIC') THEN  ISNULL(AM.ASLOBCode,'') + ISNULL(SC.code,'') COLLATE DATABASE_DEFAULT
	--WHEN    MTI.TRANSACTION_INSURER_CODE ='AWLB' THEN CASE NULLIF(ape.SIF_OIF,'Uncoded') WHEN 'SIF' THEN 'MYTF' WHEN 'OIF' THEN 'OFGTF' ELSE 'MYTF' END 
	--WHEN   MTI.TRANSACTION_INSURER_CODE ='AWLB' THEN 'MIF' 
	WHEN   MTI.TRANSACTION_INSURER_CODE ='AWLB' THEN CASE WHEN APE.SIF_OIF ='RMF' THEN 'RMF' WHEN APE.SIF_OIF='ROF' THEN 'ROF'ELSE 'MIF' END
	--WHEN    MTI.TRANSACTION_INSURER_CODE ='AWSP' THEN CASE NULLIF(ape.SIF_OIF,'Uncoded') WHEN 'SIF' THEN 'SGTF' WHEN 'OIF' THEN 'OFGTF' ELSE IIF(Sun6_accountcode='10704','SGTF','OFGTF') END 
	WHEN   MTI.TRANSACTION_INSURER_CODE IN ('AWSP')  THEN   ISNULL( iif (ape.SIF_OIF IN ('Uncoded',''),NULL,ape.SIF_OIF)  ,V6_acct.sifoif)
	WHEN    MTI.TRANSACTION_INSURER_CODE ='AWLL' AND    COALESCE(apae.AFFILIATE_BRANCH_CD, NULLIF(BR.TXN_BRCH_CD,'-9999' ), BRM.SUNBranch COLLATE DATABASE_DEFAULT ) ='SNGLYD'  AND ape.SIF_OIF='SIF' then COALESCE(NULLIF(MPD.UW__1,'1900') , CAST(YEAR(accounting_period_date)AS CHAR(4)) ) +'SGTF'  
	WHEN    MTI.TRANSACTION_INSURER_CODE ='AWLL' AND    COALESCE(apae.AFFILIATE_BRANCH_CD, NULLIF(BR.TXN_BRCH_CD,'-9999' ), BRM.SUNBranch COLLATE DATABASE_DEFAULT ) ='SNGLYD'  AND ape.SIF_OIF='OIF' then COALESCE(NULLIF(MPD.UW__1,'1900') , CAST(YEAR(accounting_period_date)AS CHAR(4)) ) +'OFGTF' 
	WHEN    MTI.TRANSACTION_INSURER_CODE IN ('AWAL','AWLL')  then COALESCE(NULLIF(MPD.UW__1,'1900'), CAST(YEAR(accounting_period_date)AS CHAR(4)) )
	ELSE ''
 END  +
				CASE
					WHEN MTI.TRANSACTION_INSURER_CODE IN ('AWLB') THEN
					                                                    CASE WHEN mpd.BRKR_CTRY = 'LABUAN' THEN 'L'
					                                                         WHEN mpd.BRKR_CTRY = 'MALAYSIA' THEN 'M'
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
					isnull(sol.mas_CLASS,'ZZZ')
					ELSE ''
				END

 ,L01=DL1M.l1
 ,mbu=DL1M.MBU
 ,RPTCURR1_CD=DL1M.RPT_CURR_CODE_1
 ,RPTCURR1 = IIF(rdc.source_key IN (4,5,6,7,9,10,11,18,17) AND ISNULL(RDC.IS_PROCEDE,0)=0 ,RPTCURR1, CAST( RTOCUSD.ExchangeRate * ( 1/RT1.ExchangeRate) AS FLOAT))  -- only set if not AAO
 ,RPTCURR2_CD=DL1M.RPT_CURR_CODE_2

 ,RPTCURR2 = IIF(rdc.source_key IN (4,5,6,7,9,10,11,18,17),RPTCURR2, CAST(RTOCUSD.ExchangeRate * (1/RT2.ExchangeRate) AS FLOAT))  -- only set if not AAO

  ,SETTL_RPTCURR1 = CAST(SRTOCUSD.ExchangeRate  * ( 1/SRT1.ExchangeRate) AS FLOAT)
  ,SETTL_RPTCURR2=  CAST(SRTOCUSD.ExchangeRate  * ( 1/SRT2.ExchangeRate) AS FLOAT)
 ,l02=isnull(DL2M.L2,'ZZZ')
 ,l03=ISNULL(NULLIF(DL3M.l3,'ZZZ'),'CHC0101') -- sets to healthcare default for RSDA only
 ,l06=D6.l6
 --SF-62 CHANGE
 ,L07 = CASE WHEN TT.TXN_TYPE_CD NOT IN ('CSH', 'JNL') THEN SOL.Fairfax_LOB_LCode+ ISNULL(PG.FairFaxAbbrv_Code,'ZZZ') COLLATE DATABASE_DEFAULT 
 ELSE NULL END 
 ,Gd1=CASE WHEN rdc.source_key IN (5,6,7,18) THEN 'PREMIUM' 
		   WHEN RDC.source_key IN (9,10) THEN 'FIRSTGEN'	
		   WHEN RDC.source_key IN (11) THEN 'WEBSURE'
		   WHEN RDC.source_key IN (12) THEN 'ONESHIELD'
		   WHEN RDC.source_key IN (17) THEN 'EBAO'
		   ELSE   ISNULL(MPD.POLICY_SOURCE,'ZZZ')
	 END
  ,gd8= CASE MTI.TRANSACTION_INSURER_CODE 
		 WHEN 'AWSP' THEN ISNULL(DG8M.[GD8-SG],'OTHERS') 
	     WHEN 'AWAS' THEN ISNULL(DG8M.[GD8-HK],'OTHERS') 
		 ELSE ''
		END
 FROM EDW_PREPROD.[WHSUSR].RS_DIRECT_ACCOUNT RDC 
 LEFT JOIN EDW_PREPROD..solvency_II_regulatory_lookup SOL ON SOL.solvency_II_regulatory_key=RDC.solvency_II_regulatory_key
 LEFT JOIN  EDW_PREPROD.dbo.MAP_ACCT_MSTR_EDW ATC ON RDC.ACCT_MSTR_OID = ATC.BE_ID
   -------UPDATE L07 code for all transaction type except CSH & JNL in table EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT as part of SF-62-------------------------------
LEFT JOIN EDW_PREPROD.dbo.MAP_PARTICIPANT_EDW MPE ON RDC.PART_OID = MPE.BE_ID AND MPE.END_DATE = '12/31/9999'
LEFT JOIN [MDS].[mdm].[Participant] P ON P.code=MPE.PART_CD COLLATE DATABASE_DEFAULT
LEFT JOIN [MDS].[mdm].Participant_Groups PG ON P.[Participant Group_ID]=PG.ID
LEFT JOIN [EDW_PREPROD].[dbo].[MAP_TRANSACTION_TYPE_EDW] TT ON TT.BE_ID = RDC.TXN_TYPE_OID  AND TT.END_DATE = '9999-12-31'  
-------------------------------------------------------------------------------------------------------------------------------------------------------
 LEFT JOIN  accounting.dbo.Genius_Acc_Map Acc ON Acc.Account_Master_Seq = ATC.ACCT_MSTR_CD COLLATE Latin1_General_CI_AI
 LEFT JOIN [Accounting].dbo.[Genius_Cash_Account_Maping] V6_acct ON V6_acct.Sun4_Accountcode = Acc.Sun_GL_Account
 LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ORGCUR ON ORGCUR.BE_ID = RDC.ORIG_ORIG_CURR_OID
LEFT JOIN  [EDW_PREPROD]..MAP_TRANSACTION_INSURER_EDW MTI ON RDC.TRANSACTION_INSURER_OID= MTI.BE_ID AND MTI.END_DATE='9999-12-31'
 LEFT JOIN EDW_PREPROD..MAP_POLICY_DIRECT MPD ON MPD.BE_ID=RDC.DIRECT_MSTR_PLCY_OID-- AND MPD.END_DATE='9999-12-31'
LEFT OUTER JOIN EDW_PREPROD.cognos.att_brkr ABE ON ABE.old_be_id=MPD.BRKR AND ABE.end_date = '9999-12-31 00:00:00.000'
LEFT OUTER JOIN  EDW_PREPROD.dbo.MAP_AAO_BROKER_TYPE MAB  ON MAB.CompanyCode = ABE.BRKR_CD COLLATE DATABASE_DEFAULT
LEFT OUTER JOIN  DM_DataStandard..DirectGD8Mapping DG8M  ON MAB.BrokerTypeCode = DG8M.Broker_Type_Code AND ISNULL(ABE.[role],'')=ISNULL(NULLIF(DG8M.PartyRole,''),ISNULL(abe.[role],'')) COLLATE DATABASE_DEFAULT
LEFT JOIN EDW_PREPROD..MAP_TRANSACTION_ASLOB_EDW ASLOB ON RDC.TRANSACTION_ASLOB_OID=ASLOB.BE_ID AND ASLOB.END_DATE='9999-12-31'
LEFT OUTER JOIN DM_DataStandard.[SunGL].[ASLOBMap] AM ON AM.EdwASLOBCode=ASLOB.TRANSACTION_ASLOB_CODE COLLATE DATABASE_DEFAULT
LEFT JOIN EDW_PREPROD..MAP_TRX_BRCH  BR ON RDC.TXN_BRCH_OID=br.BE_ID AND BR.END_DATE='9999-12-31'
LEFT JOIN EDW_PREPROD..MAP_TRANSACTION_LOB_EDW LOB ON RDC.TRANSACTION_LOB_OID = LOB.BE_ID AND LOB.END_DATE='9999-12-31'
LEFT JOIN EDW_PREPROD..ATT_PLCY_EDW APE ON APE.MSTR_PLCY_CD=MPD.MSTR_PLCY_CD   AND APE.END_DATE='9999-12-31'
LEFT JOIN #BRM BRM ON  RDC.ACCT_MSTR_OID=BRM.BE_ID
LEFT JOIN EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW APAE ON APAE.PLCY_NBR= MPD.PLCY_NBR
OUTER APPLY (SELECT TOP 1 * FROM  DM_DataStandard.dbo.DirectL1Mapping DL1M WHERE 1=1 
AND ISNULL(NULLIF(CAST(DL1M.LegalEntityCode  AS VARCHAR(100)),'%') ,ISNULL(MTI.TRANSACTION_INSURER_CODE,'')) = ISNULL(MTI.TRANSACTION_INSURER_CODE,'')  
AND ISNULL(NULLIF(CAST(DL1M.BranchCode       AS VARCHAR(100)),'%') ,ISNULL(  COALESCE(apae.AFFILIATE_BRANCH_CD, NULLIF(BR.TXN_BRCH_CD,'-9999' ), BRM.SUNBranch COLLATE DATABASE_DEFAULT ) ,''))		 = ISNULL( COALESCE(apae.AFFILIATE_BRANCH_CD, NULLIF(BR.TXN_BRCH_CD,'-9999' ), BRM.SUNBranch COLLATE DATABASE_DEFAULT  ),'')
AND ISNULL(NULLIF(CAST(DL1M.RISK_LOC_CTRY_CD AS VARCHAR(100)),'%') ,ISNULL(mpd.RISK_LOC_CTRY_CD,'') )	     = ISNULL(mpd.RISK_LOC_CTRY_CD,'') 									
  ORDER BY Priority_Key DESC  ) DL1M
OUTER APPLY (SELECT TOP 1 * FROM DM_DataStandard.dbo.DirectL2Mapping DL2M WHERE 1=1
AND ISNULL(NULLIF(CAST(DL2M.BranchCode       AS VARCHAR(100)),'%') ,ISNULL( COALESCE( NULLIF(BR.TXN_BRCH_CD,'-9999' ), BRM.SUNBranch COLLATE DATABASE_DEFAULT  ),''))				 = ISNULL( COALESCE( NULLIF(BR.TXN_BRCH_CD,'-9999' ), BRM.SUNBranch COLLATE DATABASE_DEFAULT  ),'')
AND ISNULL(NULLIF(CAST(DL2M.awwflag       AS VARCHAR(100)),'%') ,ISNULL(APE.AwwFlag,''))				 = ISNULL(APE.AwwFlag,'')
AND ISNULL(NULLIF(CAST(DL2M.ASSMD_DIRECT_CD  AS VARCHAR(100)),'%') ,ISNULL(MPD.ASSMD_DIRECT_CD,''))				 = ISNULL(MPD.ASSMD_DIRECT_CD,'')
AND ISNULL(NULLIF(CAST(DL2M.prod_dept_cd   AS VARCHAR(100)),'%') ,ISNULL( MPD.PLCY_PROD_DEPT_CD ,''))				 = ISNULL( MPD.PLCY_PROD_DEPT_CD ,'') 
AND ISNULL(NULLIF(CAST(DL2M.fwwflag   AS VARCHAR(100)),'%') ,ISNULL( LEFT(@FFWWcode,1),''))				 = ISNULL( IIF(LEFT(@FFWWcode,1) ='S' AND @REINSDESIGNATIONCODE1 <>'RD104','S',IIF(LEFT(@FFWWcode,1) IN ('S','P'),'P','')),'') 
AND ISNULL(NULLIF(CAST(DL2M.RD1   AS VARCHAR(100)),'%') ,ISNULL(IIF((@REINSDESIGNATIONCODE1 ='RD104' AND @FFWWcode IS Not NULL ),'','Y'),''))				 =  ISNULL(IIF((@REINSDESIGNATIONCODE1 ='RD104' AND @FFWWcode IS Not NULL ),'','Y'),'') COLLATE DATABASE_DEFAULT
  ORDER BY Priority_Key DESC  ) DL2M
LEFT JOIN DM_DataStandard.dbo.DirectL6Mapping D6 ON  ISNULL( COALESCE( NULLIF(BR.TXN_BRCH_CD,'-9999' ), BRM.SUNBranch COLLATE DATABASE_DEFAULT  ),'')  = D6.branchcode
 LEFT JOIN #GENIUS_CONTRAS  GC ON RDC.AuditNumber=GC.AuditNumber AND mpd.POLICY_SOURCE='Genius'
LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES RTOCUSD ON RTOCUSD.ISOCode COLLATE DATABASE_DEFAULT=ORGCUR.ORIG_CURR_CD  AND RTOCUSD.JoinMonth= COALESCE( GC.OriginalPeriod, FORMAT(  RDC.accounting_period_date, 'yyyy/MM', 'en-US' ))
LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES RT1 ON RT1.ISOCode COLLATE DATABASE_DEFAULT=DL1M.RPT_CURR_CODE_1  AND RT1.JoinMonth=COALESCE( GC.OriginalPeriod, FORMAT(  RDC.accounting_period_date, 'yyyy/MM', 'en-US' ))
LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES RT2 ON RT2.ISOCode COLLATE DATABASE_DEFAULT=DL1M.RPT_CURR_CODE_2  AND RT2.JoinMonth=COALESCE( GC.OriginalPeriod, FORMAT(  RDC.accounting_period_date, 'yyyy/MM', 'en-US' ))   

 LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY SORGCUR on SORGCUR.BE_ID = RDC.SETTLEMENT_ORIG_CURR_OID
LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES SRTOCUSD ON SRTOCUSD.ISOCode COLLATE DATABASE_DEFAULT=SORGCUR.ORIG_CURR_CD  AND SRTOCUSD.JoinMonth= COALESCE( GC.OriginalPeriod, FORMAT(  RDC.accounting_period_date, 'yyyy/MM', 'en-US' ))
LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES SRT1 ON SRT1.ISOCode COLLATE DATABASE_DEFAULT=DL1M.RPT_CURR_CODE_1  AND SRT1.JoinMonth=COALESCE( GC.OriginalPeriod, FORMAT( RDC.accounting_period_date, 'yyyy/MM', 'en-US' ))
LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES SRT2 ON SRT2.ISOCode COLLATE DATABASE_DEFAULT=DL1M.RPT_CURR_CODE_2  AND SRT2.JoinMonth=COALESCE( GC.OriginalPeriod, FORMAT(  RDC.accounting_period_date, 'yyyy/MM', 'en-US' ))   

LEFT JOIN DM_DataStandard..STATECODE SC ON SC.State    =  MPD.ASSRD_ST 
OUTER APPLY (SELECT TOP 1 * FROM  DM_DataStandard.dbo.DirectL3Mapping DL3M WHERE 1=1
AND ISNULL(NULLIF(CAST( DL3M.prod_dept_cd   AS VARCHAR(100)),'%') ,ISNULL( MPD.PLCY_PROD_DEPT_CD ,''))				 = ISNULL( MPD.PLCY_PROD_DEPT_CD ,'')
AND ISNULL(NULLIF(CAST(DL3M.lob_cd AS VARCHAR(100)),'%'),ISNULL(lob.TRANSACTION_LINE_OF_BUSIN,''))= ISNULL(lob.TRANSACTION_LINE_OF_BUSIN,'') 
AND ISNULL(NULLIF(CAST(DL3M.legalentitycode AS VARCHAR(100)),'%'),ISNULL(MTI.TRANSACTION_INSURER_CODE COLLATE DATABASE_DEFAULT,''))= ISNULL(MTI.TRANSACTION_INSURER_CODE COLLATE DATABASE_DEFAULT,'') 
AND ISNULL(NULLIF(CAST(DL3M.BranchCode       AS VARCHAR(100)),'%') ,ISNULL( COALESCE(NULLIF(BR.TXN_BRCH_CD,'-9999' ), BRM.SUNBranch COLLATE DATABASE_DEFAULT  ),''))				 = ISNULL( COALESCE( NULLIF(BR.TXN_BRCH_CD,'-9999' ), BRM.SUNBranch COLLATE DATABASE_DEFAULT  ),'')
AND ISNULL(NULLIF(CAST(DL3M.BusinessType  AS VARCHAR(100)),'%') ,ISNULL(APE.US_BUSINESS_TYPE_FLAG,'')) = ISNULL(APE.US_BUSINESS_TYPE_FLAG,'')  
ORDER BY Priority_Key DESC  )  DL3M
WHERE RDC.accounting_period_date = @accounting_period_for_load
AND (RDC.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(RDC.accounting_period_date, RDC.insert_datetime, @builds_count) = 1 )
-- and rdc.source_key='9'
-- if source_key is default, select all sources, if not select just specified source key
AND EXISTS ( SELECT 1 FROM insight.dbo.sources ISB 
	 WHERE ISNULL(RDC.source_KEY,0) =  IIF(@source_key=0,ISNULL(RDC.source_key,0),@source_key)
	 AND ISNULL(rdc.source_key,0) =  IIF(  NULLIF(RDC.source_key,0) IS NULL,0,isb.source_key))
---Exclude Premium-non procede rows from Default Run
AND CASE WHEN @source_key = 0 AND rdc.source_key  IN (5,7,18,17) AND ISNULL(rdc.is_procede,0)= 0 THEN 0 ELSE 1 END = 1

 UPDATE EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT
 SET AP_BANK_RPTCURR1_CD=dM.RPT_CURR_CODE_1,
	 AP_BANK_RPTCURR2_CD=DM.RPT_CURR_CODE_2,
	 AP_BANK_FROM_USD_RPTCURR1=1/RT1.ExchangeRate,
	 AP_BANK_FROM_USD_RPTCURR2=1/RT2.ExchangeRate,
	 FROM_USD_RPTCURR1=1/rt3.ExchangeRate,
	 FROM_USD_RPTCURR2=1/rt4.ExchangeRate
 FROM EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT RDA
     LEFT JOIN EDW_PREPROD..MAP_POLICY_DIRECT MPD ON MPD.BE_ID=RDA.DIRECT_MSTR_PLCY_OID-- AND MPD.END_DATE='9999-12-31'
LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PYMNT_TYP_EDW PTE ON  PTE.BE_ID = RDA.PYMNT_TYP_ID
 LEFT JOIN [Accounting].[dbo].[MBU_LegalEntity_Map_V6] M ON m.V4_LEGAL_ENTITY= LEFT(RDA.BANK_ACCT_DESC,3) COLLATE DATABASE_DEFAULT
 LEFT JOIN (SELECT DISTINCT L1, MBU, RPT_CURR_CODE_1,RPT_CURR_CODE_2 FROM DM_DataStandard..DirectL1Mapping) DM ON  dm.L1 = IIF( LEFT(RDA.BANK_ACCT_DESC,3)='DNA' AND  RIGHT(RDA.BANK_ACCT_DESC,5) IN ('10357','10363'),'DNC', m.L01_ENTITY) COLLATE DATABASE_DEFAULT
 LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES RT1 ON RT1.ISOCode COLLATE DATABASE_DEFAULT=dm.RPT_CURR_CODE_1  AND RT1.JoinMonth=FORMAT( RDA.accounting_period_date, 'yyyy/MM', 'en-US' )
 LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES RT2 ON RT2.ISOCode COLLATE DATABASE_DEFAULT=DM.RPT_CURR_CODE_2  AND RT2.JoinMonth=FORMAT( RDA.accounting_period_date, 'yyyy/MM', 'en-US' )
 LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES RT3 ON RT3.ISOCode COLLATE DATABASE_DEFAULT=RDA.RPTCURR1_CD  AND RT3.JoinMonth=FORMAT( RDA.accounting_period_date, 'yyyy/MM', 'en-US' )
 LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES RT4 ON RT4.ISOCode COLLATE DATABASE_DEFAULT=RDA.RPTCURR2_CD  AND RT4.JoinMonth=FORMAT( RDA.accounting_period_date, 'yyyy/MM', 'en-US' )
 WHERE RDA.accounting_period_date = @accounting_period_for_load
 AND (RDA.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(RDA.accounting_period_date, RDA.insert_datetime, @builds_count) = 1 )
 -- and rda.source_key='9'
 -- if source_key is default, select all sources, if not select just specified source key
 AND EXISTS ( SELECT 1 FROM insight.dbo.sources ISB 
	 WHERE ISNULL(RDA.source_KEY,0) =  IIF(@source_key=0,ISNULL(RDA.source_key,0),@source_key)
	 AND ISNULL(RDA.source_key,0) =  IIF(  NULLIF(RDA.source_key,0) IS NULL,0,isb.source_key))

  UPDATE RDC 
  SET l02='NAZ',
  l03='XPR9901',
  l06='UNYC',
  l10='000'
  FROM EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT RDC 
  LEFT JOIN EDW_PREPROD..MAP_TRANSACTION_INSURER_EDW MTI ON RDC.TRANSACTION_INSURER_OID= MTI.BE_ID AND MTI.END_DATE='9999-12-31'
  LEFT JOIN EDW_PREPROD..MAP_POLICY_DIRECT MPD ON MPD.BE_ID=RDC.DIRECT_MSTR_PLCY_OID-- AND MPD.END_DATE='9999-12-31'
  LEFT JOIN #BRM BRM ON  RDC.ACCT_MSTR_OID=BRM.BE_ID
  LEFT JOIN EDW_PREPROD..MAP_TRX_BRCH  BR ON RDC.TXN_BRCH_OID=br.BE_ID AND BR.END_DATE='9999-12-31'
 WHERE RDC.accounting_period_date = @accounting_period_for_load
 AND (RDC.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(RDC.accounting_period_date, RDC.insert_datetime, @builds_count) = 1 )
 -- if source_key is default, select all sources, if not select just specified source key
 AND EXISTS ( SELECT 1 FROM insight.dbo.sources ISB
	 WHERE ISNULL(RDC.source_KEY,0) =  IIF(@source_key=0,ISNULL(RDC.source_key,0),@source_key)
	 AND ISNULL(rdc.source_key,0) =  IIF(  rdc.source_key IS NULL,0,isb.source_key))
 AND MTI.TRANSACTION_INSURER_CODE IN ('NUIC','AWAU')
 AND plcy_NBR='UNCODED'
 AND ISNULL( COALESCE( NULLIF(BR.TXN_BRCH_CD,'-9999' ), BRM.SUNBranch COLLATE DATABASE_DEFAULT  ),'') =''


--UPDATE FOR WEBSURE ENTRIES WHERE NO POLICY NUMBER IS AVAILABLE
IF @source_key IN (0,11)
BEGIN
UPDATE EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT
SET L02 = 'GLD', L03 = 'CCD0101'
WHERE L02 = 'GLZ'
AND L03 = 'CHC0101'
AND DIRECT_MSTR_PLCY_OID = '9033237' -- Unknown policy number
AND source_key = 11  -- WEBSURE
AND accounting_period_date = @accounting_period_for_load
AND (insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(accounting_period_date, insert_datetime, @builds_count) = 1 )
END
  
  DROP TABLE #GENIUS_CONTRAS
  DROP TABLE #BRM


-- EUC Sol2 L10 update -- Gray E. Feb 5th, 2018
UPDATE 
	rsa 
SET 
	L10=ISNULL(NULLIF(CAST(Sol2Map.[EUC L10 Coding] AS VARCHAR(5)),''),'ZZZ')
FROM
	EDW_PREPROD.whsusr.RS_DIRECT_ACCOUNT rsa
	LEFT JOIN EDW_PREPROD.dbo.solvency_II_regulatory_lookup sol2Lookup
		ON rsa.solvency_II_regulatory_key=sol2Lookup.solvency_II_regulatory_key
	LEFT JOIN  mds.mdm.Solvency_Class Sol2Map 
		ON sol2Lookup.[EIOPA_(AWAC_Europe_-_Solvency_II_Lines_of_business)]=Sol2Map.[Eiopa Line of Business] COLLATE DATABASE_DEFAULT AND Sol2Map.VersionFlag='Current'
WHERE rsa.accounting_period_date = @accounting_period_for_load
 AND (rsa.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rsa.accounting_period_date, rsa.insert_datetime, @builds_count) = 1 )
 AND EXISTS ( SELECT 1 FROM insight.dbo.sources ISB
	 WHERE ISNULL(rsa.source_KEY,0) =  IIF(@source_key=0,ISNULL(rsa.source_key,0),@source_key)
	 AND ISNULL(rsa.source_key,0) =  IIF(  rsa.source_key IS NULL,0,isb.source_key))
 AND rsa.MBU='EUC'

-- ==========================================================================================
-- Run for Premium SG & HK only, l03 and L10 handling for Cash data (non policy)
-- ==========================================================================================
IF @source_key IN (5,7)
BEGIN

--DECLARE @accounting_period_for_load DATETIME = '2018-11-01'
		DECLARE	@startdate	DATE,
				@enddate	DATE
		SELECT	@startdate	= CONVERT(DATE,pap.accounting_period_close_date + 1) ,
				@enddate	= CONVERT(DATE,ap.accounting_period_close_date)
		FROM	EDW_PREPROD.dbo.accounting_periods				AS ap
				LEFT JOIN EDW_PREPROD.dbo.accounting_periods	AS pap	ON pap.accounting_period_date = DATEADD(MONTH,-1,ap.accounting_period_date)
		WHERE	ap.accounting_period_date = @accounting_period_for_load ;

		IF OBJECT_ID('tempdb.dbo.#premium_cash_additional') IS NOT NULL
		DROP TABLE #premium_cash_additional

		SELECT	a.trnty1+'_'+a.docno+'_'+a.acno AS TRANS_REF1,
				a.acno,x.cntry,a.region,so.sif_oif,
				a.prfcde,a.class,mpl.l3_code,
				IIF(mpl.l3_code IS NULL,'ZZZ', 
				CASE WHEN x.cntry = 'S' THEN 'S'
					 WHEN x.cntry = 'O' AND so.SIF_OIF='SIF' THEN 'S'
					 WHEN x.cntry IN ('B','CA','I','L','M','MY','P','T','V','V1' ) THEN 'A' ELSE 'O' END + ISNULL(pl.mas_code,'ZZ')) AS l10suffix
					 ,GD8.[GD8-SG]
		INTO	#premium_cash_additional
		FROM	AW_SRC.premium_singapore.acm001 AS a 
				LEFT JOIN AW_SRC.premium_singapore.xmm600 AS x ON x.acno = a.acno
				LEFT JOIN AW_SRC.premium_singapore.xmm022 so ON so.acccod = x.acccod
				LEFT JOIN AW_SRC.premium_singapore.xmm011 AS x2 ON x2.cntry = x.cntry
				LEFT JOIN DM_DataStandard.premium.map_profitcenter_l3 AS mpl ON mpl.prfcde = a.prfcde
				LEFT JOIN DM_DataStandard.premium.map_premium_lob as pl ON pl.source_key=5 AND a.class = pl.SectionCode AND pl.isclass =1
				LEFT JOIN DM_DataStandard.DBO.DirectGD8Mapping AS GD8	ON GD8.Broker_Type_Code = X.clicod COLLATE DATABASE_DEFAULT
		WHERE	a.trndat BETWEEN @startdate AND @enddate 
		AND a.trnty1 NOT IN ('Y','Z');

		CREATE INDEX IX_TRANSREF1 ON #premium_cash_additional(TRANS_REF1);

UPDATE	rda
SET		rda.L03 = IIF(@source_key=7, NULL , IIF(aam.mnr_ac_type = 'BNK' AND aam.acct_cd NOT IN ('52009'),NULL,rda.L03) ), 
		rda.L10 = IIF(@source_key=7, NULL , IIF(aam.mnr_ac_type = 'BNK',CAST(gcam.SIFOIF AS VARCHAR(10)) COLLATE DATABASE_DEFAULT +'ZZZ',rda.L10) ),
		rda.L02 = IIF(@source_key=7, NULL , IIF(aam.mnr_ac_type = 'BNK' AND aam.acct_cd NOT IN ('52009'),NULL,rda.L02 )),
		rda.GD8 = IIF(@source_key=7, NULL , IIF(aam.mnr_ac_type = 'BNK' AND aam.acct_cd NOT IN ('52009'),NULL,rda.GD8 ))
FROM	EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT AS rda
		--INNER JOIN EDW_PREPROD.cognos.att_orig_curr AS aoc        ON aoc.old_be_id = rda.ORIG_ORIG_CURR_OID           AND aoc.end_date = '9999-12-31'
		INNER JOIN EDW_PREPROD.cognos.att_jrnl AS aj        ON aj.old_be_id = rda.JRNL_OID           AND aj.end_date = '9999-12-31'
		INNER JOIN EDW_PREPROD.cognos.att_acct_mstr AS aam        ON aam.old_be_id = rda.ACCT_MSTR_OID           AND aam.end_date = '9999-12-31'
		INNER JOIN EDW_PREPROD.cognos.att_txn_type AS at        ON at.old_be_id = rda.TXN_TYPE_OID           AND at.end_date = '9999-12-31'
		LEFT JOIN Accounting.dbo.Genius_Cash_Account_Maping AS gcam ON gcam.Sun6_accountcode = aam.acct_cd COLLATE DATABASE_DEFAULT
WHERE	rda.source_key = @source_key
		AND rda.accounting_period_date = @accounting_period_for_load
		AND (rda.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rda.accounting_period_date, rda.insert_datetime, @builds_count) = 1 )
		AND aj.jrnl_cd = '1'
		AND at.txn_type_cd = 'CSH'
		AND ISNULL(rda.is_procede,0) = 0;

UPDATE	rda
SET		rda.L03 = IIF(@source_key=7, NULL , IIF(aam.acct_cd='23001',NULL,ISNULL(pca.l3_code,rda.L03)) ),
		rda.L10	= IIF(@source_key=7, NULL , CASE WHEN aam.acct_cd > '10720' THEN pca.SIF_OIF + ISNULL(pca.l10suffix COLLATE DATABASE_DEFAULT,'ZZZ') ELSE rda.L10 END  ),
		rda.GD8 = IIF(@source_key=7, NULL , IIF(aam.acct_cd > '10720',pca.[GD8-SG],rda.GD8 )),
		rda.L02 = IIF(@source_key=7, NULL , IIF(aam.acct_cd > '10720','GLZ',rda.L02 ))
FROM	EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT AS rda
--		INNER JOIN EDW_PREPROD.cognos.att_orig_curr AS aoc  ON aoc.old_be_id = rda.ORIG_ORIG_CURR_OID           AND aoc.end_date = '9999-12-31'
		INNER JOIN EDW_PREPROD.cognos.att_jrnl AS aj        ON aj.old_be_id = rda.JRNL_OID           AND aj.end_date = '9999-12-31'
		INNER JOIN EDW_PREPROD.cognos.att_acct_mstr AS aam  ON aam.old_be_id = rda.ACCT_MSTR_OID           AND aam.end_date = '9999-12-31'
		INNER JOIN EDW_PREPROD.cognos.att_txn_type AS at    ON at.old_be_id = rda.TXN_TYPE_OID           AND at.end_date = '9999-12-31'
		LEFT JOIN #premium_cash_additional AS pca ON pca.TRANS_REF1 = rda.TRANS_REF1 COLLATE DATABASE_DEFAULT
WHERE	rda.source_key = @source_key
		AND rda.accounting_period_date = @accounting_period_for_load
		AND (rda.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rda.accounting_period_date, rda.insert_datetime, @builds_count) = 1 )
		AND aj.jrnl_cd = '1'
		AND at.txn_type_cd = 'CSH'
		AND ISNULL(rda.is_procede,0) = 0;

		--Default L03 for SG Account 61601 
		UPDATE	rda
SET		rda.L03 = IIF(@source_key=7, NULL , ISNULL(rda.L03,'ZZZ') )
FROM	EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT AS rda
		--INNER JOIN EDW_PREPROD.cognos.att_orig_curr AS aoc        ON aoc.old_be_id = rda.ORIG_ORIG_CURR_OID           AND aoc.end_date = '9999-12-31'
		INNER JOIN EDW_PREPROD.cognos.att_jrnl AS aj        ON aj.old_be_id = rda.JRNL_OID           AND aj.end_date = '9999-12-31'
		INNER JOIN EDW_PREPROD.cognos.att_acct_mstr AS aam        ON aam.old_be_id = rda.ACCT_MSTR_OID           AND aam.end_date = '9999-12-31'
		INNER JOIN EDW_PREPROD.cognos.att_txn_type AS at        ON at.old_be_id = rda.TXN_TYPE_OID           AND at.end_date = '9999-12-31'
		LEFT JOIN Accounting.dbo.Genius_Cash_Account_Maping AS gcam ON gcam.Sun6_accountcode = aam.acct_cd COLLATE DATABASE_DEFAULT
WHERE	rda.source_key = @source_key
		AND rda.accounting_period_date = @accounting_period_for_load
		AND (rda.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rda.accounting_period_date, rda.insert_datetime, @builds_count) = 1 )
		AND aj.jrnl_cd = '1'
		AND at.txn_type_cd = 'CSH'
		AND aam.acct_cd = '61601'
		AND ISNULL(rda.is_procede,0) = 0;


--SF-158 L10 Update Block		   
;WITH cash_allocations
		AS(

		SELECT	a.trnty1+'_'+a.docno+'_'+a.acno AS TRANS_REF1,
						a.acno, so.sif_oif,
						 mpl.l3_code,
						IIF(mpl.l3_code IS NULL,'ZZZ', 
						CASE WHEN x.cntry = 'S' THEN 'S'
							 WHEN x.cntry = 'O' AND so.SIF_OIF='SIF' THEN 'S'
							 WHEN x.cntry IN ('B','CA','I','L','M','MY','P','T','V','V1' ) THEN 'A' ELSE 'O' END + ISNULL(pl.mas_code,'ZZ')) AS l10suffix
				FROM	AW_SRC.premium_singapore.acm001 AS a 
						LEFT JOIN AW_SRC.premium_singapore.xmm600 AS x ON x.acno = a.acno
						LEFT JOIN AW_SRC.premium_singapore.xmm022 so ON so.acccod = x.acccod 
						LEFT JOIN DM_DataStandard.premium.map_profitcenter_l3 AS mpl ON mpl.prfcde = a.prfcde
						LEFT JOIN DM_DataStandard.premium.map_premium_lob as pl ON pl.source_key=5 AND a.class = pl.SectionCode AND pl.isclass =1
				WHERE	a.trndat >='2015-04-01' 
				--AND a.trnty1 NOT IN ('M','O','R','T','P','U','X','W') 
				--AND a.trnty1+'_'+a.docno+'_'+a.acno ='Y_2578573_R120SR0'
		)
		UPDATE RDA 
		SET
			L10 = pca.SIF_OIF + ISNULL(pca.l10suffix COLLATE DATABASE_DEFAULT,'ZZZ') 
		FROM EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT RDA
		LEFT JOIN cash_allocations AS pca ON pca.TRANS_REF1 = IIF(rda.TRANS_REF1='FX GAIN/LOSS ADJ',rda.TRANS_REF2,rda.TRANS_REF1) COLLATE DATABASE_DEFAULT
		WHERE 
		accounting_period_date = @accounting_period_for_load
		AND (insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(accounting_period_date, insert_datetime, @builds_count) = 1 )
		AND POLICY_SOURCE = 'PREMIUM'
		AND rda.source_key = 5
		AND ISNULL(rda.is_procede, 0) = 0
		AND rda.GROSS_RI_OID ='486618'
		AND rda.L10 IS NULL

		UPDATE RDA SET
		L10 = IIF(aam.mnr_ac_type = 'BNK',CAST(gcam.SIFOIF AS VARCHAR(10)) COLLATE DATABASE_DEFAULT +'ZZZ',rda.L10)
		FROM EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT RDA
		INNER JOIN EDW_PREPROD.cognos.att_acct_mstr AS aam  ON aam.old_be_id = rda.ACCT_MSTR_OID           AND aam.end_date = '9999-12-31'
		INNER JOIN Accounting.dbo.Genius_Cash_Account_Maping AS gcam ON gcam.Sun6_accountcode = aam.acct_cd COLLATE DATABASE_DEFAULT
		WHERE 
		accounting_period_date = @accounting_period_for_load
		AND (insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(accounting_period_date, insert_datetime, @builds_count) = 1 )
		AND POLICY_SOURCE = 'PREMIUM'
		AND rda.source_key = 5
		AND ISNULL(rda.is_procede, 0) = 0
		AND rda.GROSS_RI_OID ='486618'
		--AND rda.L10 IS NULL
		AND  LEFT(RDA.TRANS_REF1, 1) IN ('Y','Z')
		AND RDA.JRNL_OID = '7061342'

END

-- ==========================================================================================
-- Copy above section for Premium AU, l03 and L10 handling for Cash data (non policy)
-- ==========================================================================================
IF @source_key IN (18)
BEGIN

--DECLARE @accounting_period_for_load DATETIME = '2018-11-01'
		DECLARE	@startdate_au	DATE,
				@enddate_au	DATE
		SELECT	@startdate	= CONVERT(DATE,pap.accounting_period_close_date + 1) ,
				@enddate_au	= CONVERT(DATE,ap.accounting_period_close_date)
		FROM	EDW_PREPROD.dbo.accounting_periods				AS ap
				LEFT JOIN EDW_PREPROD.dbo.accounting_periods	AS pap	ON pap.accounting_period_date = DATEADD(MONTH,-1,ap.accounting_period_date)
		WHERE	ap.accounting_period_date = @accounting_period_for_load ;

		IF OBJECT_ID('tempdb.dbo.#premium_cash_additional_au') IS NOT NULL
		DROP TABLE #premium_cash_additional_au

		SELECT	a.trnty1+'_'+a.docno+'_'+a.acno AS TRANS_REF1,
				a.acno,x.cntry,a.region,so.sif_oif,
				a.prfcde,a.class,mpl.l3_code,
				IIF(mpl.l3_code IS NULL,'ZZZ', 
				CASE WHEN x.cntry = 'S' THEN 'S'
					 WHEN x.cntry = 'O' AND so.SIF_OIF='SIF' THEN 'S'
					 WHEN x.cntry IN ('B','CA','I','L','M','MY','P','T','V','V1' ) THEN 'A' ELSE 'O' END + ISNULL(pl.mas_code,'ZZ')) AS l10suffix
					 ,GD8.[GD8-SG]
		INTO	#premium_cash_additional_au
		FROM	AW_SRC.premium_australia.acm001 AS a 
				LEFT JOIN AW_SRC.premium_australia.xmm600 AS x ON x.acno = a.acno
				LEFT JOIN AW_SRC.premium_australia.xmm022 so ON so.acccod = x.acccod
				LEFT JOIN AW_SRC.premium_australia.xmm011 AS x2 ON x2.cntry = x.cntry
				LEFT JOIN DM_DataStandard.premium.map_profitcenter_l3 AS mpl ON mpl.prfcde = a.prfcde
				LEFT JOIN DM_DataStandard.premium.map_premium_lob as pl ON pl.source_key=18 AND a.class = pl.SectionCode AND pl.isclass =1
				LEFT JOIN DM_DataStandard.DBO.DirectGD8Mapping AS GD8	ON GD8.Broker_Type_Code = X.clicod COLLATE DATABASE_DEFAULT
		WHERE	a.trndat BETWEEN @startdate AND @enddate_au 
		AND a.trnty1 NOT IN ('Y','Z');

		CREATE INDEX IX_TRANSREF1 ON #premium_cash_additional_au(TRANS_REF1);

		UPDATE	rda
		SET		rda.L03 = IIF(@source_key=7, NULL , IIF(aam.mnr_ac_type = 'BNK' AND aam.acct_cd NOT IN ('52009'),NULL,rda.L03) ), 
				rda.L10 = IIF(@source_key=7, NULL , IIF(aam.mnr_ac_type = 'BNK',CAST(gcam.SIFOIF AS VARCHAR(10)) COLLATE DATABASE_DEFAULT +'ZZZ',rda.L10) ),
				rda.L02 = IIF(@source_key=7, NULL , IIF(aam.mnr_ac_type = 'BNK' AND aam.acct_cd NOT IN ('52009'),NULL,rda.L02 )),
				rda.GD8 = IIF(@source_key=7, NULL , IIF(aam.mnr_ac_type = 'BNK' AND aam.acct_cd NOT IN ('52009'),NULL,rda.GD8 ))
		FROM	EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT AS rda
				--INNER JOIN EDW_PREPROD.cognos.att_orig_curr AS aoc        ON aoc.old_be_id = rda.ORIG_ORIG_CURR_OID           AND aoc.end_date = '9999-12-31'
				INNER JOIN EDW_PREPROD.cognos.att_jrnl AS aj        ON aj.old_be_id = rda.JRNL_OID           AND aj.end_date = '9999-12-31'
				INNER JOIN EDW_PREPROD.cognos.att_acct_mstr AS aam        ON aam.old_be_id = rda.ACCT_MSTR_OID           AND aam.end_date = '9999-12-31'
				INNER JOIN EDW_PREPROD.cognos.att_txn_type AS at        ON at.old_be_id = rda.TXN_TYPE_OID           AND at.end_date = '9999-12-31'
				LEFT JOIN Accounting.dbo.Genius_Cash_Account_Maping AS gcam ON gcam.Sun6_accountcode = aam.acct_cd COLLATE DATABASE_DEFAULT
		WHERE	rda.source_key = @source_key
				AND rda.accounting_period_date = @accounting_period_for_load
				AND (rda.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rda.accounting_period_date, rda.insert_datetime, @builds_count) = 1 )
				AND aj.jrnl_cd = '1'
				AND at.txn_type_cd = 'CSH'
				AND ISNULL(rda.is_procede,0) = 0;

		UPDATE	rda
		SET		rda.L03 = IIF(@source_key=7, NULL , IIF(aam.acct_cd='23001',NULL,ISNULL(pca.l3_code,rda.L03)) ),
				rda.L10	= IIF(@source_key=7, NULL , CASE WHEN aam.acct_cd > '10720' THEN pca.SIF_OIF + ISNULL(pca.l10suffix COLLATE DATABASE_DEFAULT,'ZZZ') ELSE rda.L10 END  ),
				rda.GD8 = IIF(@source_key=7, NULL , IIF(aam.acct_cd > '10720',pca.[GD8-SG],rda.GD8 )),
				rda.L02 = IIF(@source_key=7, NULL , IIF(aam.acct_cd > '10720','GLZ',rda.L02 ))
		FROM	EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT AS rda
		--		INNER JOIN EDW_PREPROD.cognos.att_orig_curr AS aoc  ON aoc.old_be_id = rda.ORIG_ORIG_CURR_OID           AND aoc.end_date = '9999-12-31'
				INNER JOIN EDW_PREPROD.cognos.att_jrnl AS aj        ON aj.old_be_id = rda.JRNL_OID           AND aj.end_date = '9999-12-31'
				INNER JOIN EDW_PREPROD.cognos.att_acct_mstr AS aam  ON aam.old_be_id = rda.ACCT_MSTR_OID           AND aam.end_date = '9999-12-31'
				INNER JOIN EDW_PREPROD.cognos.att_txn_type AS at    ON at.old_be_id = rda.TXN_TYPE_OID           AND at.end_date = '9999-12-31'
				LEFT JOIN #premium_cash_additional_au AS pca ON pca.TRANS_REF1 = rda.TRANS_REF1 COLLATE DATABASE_DEFAULT
		WHERE	rda.source_key = @source_key
				AND rda.accounting_period_date = @accounting_period_for_load
				AND (rda.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rda.accounting_period_date, rda.insert_datetime, @builds_count) = 1 )
				AND aj.jrnl_cd = '1'
				AND at.txn_type_cd = 'CSH'
				AND ISNULL(rda.is_procede,0) = 0;

				--Default L03 for SG Account 61601 
				UPDATE	rda
		SET		rda.L03 = IIF(@source_key=7, NULL , ISNULL(rda.L03,'ZZZ') )
		FROM	EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT AS rda
				--INNER JOIN EDW_PREPROD.cognos.att_orig_curr AS aoc        ON aoc.old_be_id = rda.ORIG_ORIG_CURR_OID           AND aoc.end_date = '9999-12-31'
				INNER JOIN EDW_PREPROD.cognos.att_jrnl AS aj        ON aj.old_be_id = rda.JRNL_OID           AND aj.end_date = '9999-12-31'
				INNER JOIN EDW_PREPROD.cognos.att_acct_mstr AS aam        ON aam.old_be_id = rda.ACCT_MSTR_OID           AND aam.end_date = '9999-12-31'
				INNER JOIN EDW_PREPROD.cognos.att_txn_type AS at        ON at.old_be_id = rda.TXN_TYPE_OID           AND at.end_date = '9999-12-31'
				LEFT JOIN Accounting.dbo.Genius_Cash_Account_Maping AS gcam ON gcam.Sun6_accountcode = aam.acct_cd COLLATE DATABASE_DEFAULT
		WHERE	rda.source_key = @source_key
				AND rda.accounting_period_date = @accounting_period_for_load
				AND (rda.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rda.accounting_period_date, rda.insert_datetime, @builds_count) = 1 )
				AND aj.jrnl_cd = '1'
				AND at.txn_type_cd = 'CSH'
				AND aam.acct_cd = '61601'
				AND ISNULL(rda.is_procede,0) = 0;

END


--Code to update L10 based on transaction description specific to genius singapore
--OIF SIF cash transactions based on mapping table dbo.LOOKUP_GENIUS_CASH_L10

IF @source_key in (0,2)
BEGIN

	UPDATE rda
		SET rda.L10 =  Lkp.L10 
	FROM EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT AS rda WITH (NOLOCK)
			INNER JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CASH_L10 AS Lkp
				ON  LEFT(LTRIM(rda.TransDesc),3) = Trans_ref
		LEFT JOIN EDW_PREPROD.cognos.att_txn_type as txn on txn.old_be_id = rda.txn_type_oid and end_date ='9999-12-31'		 
	WHERE rda.source_key = 2 
	AND rda.MBU ='ASC' 
	AND rda.DIRECT_MSTR_PLCY_OID ='9033237'
	AND rda.accounting_period_date = @accounting_period_for_load
	AND (rda.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rda.accounting_period_date, rda.insert_datetime, @builds_count) = 1 )
	AND ISNULL(rda.is_procede,0) = 0
	and txn.be_name ='cash' 
	AND ISNULL(rda.L10,'')=''
 
;WITH L10_Update_genius 
AS
(
	SELECT rda.AuditNumber,alloc.AllocationNumber ,  RDA.L10 
	FROM EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT AS rda WITH (NOLOCK)
			INNER JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT_ALLOC AS alloc WITH (NOLOCK)
						ON alloc.AuditNumber = rda.AuditNumber
						INNER JOIN EDW_PREPROD.dbo.ATT_TXN_TYPE_EDW txn ON txn.BE_ID = rda.TXN_TYPE_OID
	WHERE rda.source_key = 2 
	AND rda.MBU ='ASC'
	AND ISNULL(rda.L10,'')=''
	AND rda.DIRECT_MSTR_PLCY_OID ='9033237' 
	AND txn.TXN_TYPE_CD  IN ('JNL','CSH') AND alloc.AllocationNumber<> 0
	AND rda.accounting_period_date = @accounting_period_for_load 
	AND (rda.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rda.accounting_period_date, rda.insert_datetime, @builds_count) = 1 )
	AND ISNULL(rda.is_procede,0) = 0
)
,
MaxL10_allocation
AS
(
	SELECT L10_Update_genius.AllocationNumber,MAX (rda.L10) AS OrigL10
	FROM L10_Update_genius 
	INNER  JOIN  EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT_ALLOC AS alloc1 WITH (NOLOCK) 
						ON alloc1.AllocationNumber = L10_Update_genius.AllocationNumber AND alloc1.SOURCE_KEY=2 AND alloc1.AuditNumber NOT LIKE 'TLRI%'
	INNER  JOIN  EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT AS rda WITH (NOLOCK) 
						ON rda.AuditNumber = alloc1.AuditNumber AND rda.SOURCE_KEY=2 AND rda.MBU ='ASC'
	WHERE rda.source_key = 2 
	AND rda.MBU ='ASC'
	AND ISNULL(rda.L10,'')<>'' 
	AND ISNULL(rda.is_procede,0) = 0
	GROUP BY L10_Update_genius.AllocationNumber 

)

UPDATE L10_Update_genius
		SET L10_Update_genius.L10 = MaxL10_allocation.OrigL10
FROM MaxL10_allocation JOIN L10_Update_genius ON L10_Update_genius.AllocationNumber = MaxL10_allocation.AllocationNumber 
 

END
 
-- Update L07 code for direct -transactions for dragon assumed business for Crum and Forster
IF @source_key in (0,3)
BEGIN
	UPDATE rda
	set L07 = replace(L07, 'ZZZ', 'CNF')
	FROM EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT  rda 
		INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT pol on rda.DIRECT_MSTR_PLCY_OID = pol.BE_ID
		INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW ATT_PLCY ON POL.MSTR_PLCY_CD = ATT_PLCY.MSTR_PLCY_CD AND ATT_PLCY.END_DATE = '12/31/9999'
	WHERE rda.source_key = 3
	and rda.accounting_period_date = @accounting_period_for_load
	AND (rda.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rda.accounting_period_date, rda.insert_datetime, @builds_count) = 1 )
	and rda.ceded_mstr_plcy_oid = '9033237'
	AND ATT_PLCY.CEDENT_CARRIER = 'United States Fire Insurance Company'
END
-- ==========================================================================================
---L10 code update for eBao Bank codes
-- ==========================================================================================
IF @source_key IN (17)
BEGIN

		UPDATE	rda
SET		rda.POLICY_SOURCE = ISNULL(mpd.POLICY_SOURCE,rda.POLICY_SOURCE )
FROM	EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT AS rda
		LEFT JOIN EDW_PREPROD..MAP_POLICY_DIRECT MPD ON MPD.BE_ID=rda.DIRECT_MSTR_PLCY_OID-- AND MPD.END_DATE='9999-12-31'        
WHERE	rda.source_key = @source_key
		AND rda.accounting_period_date >= @accounting_period_for_load
		AND ISNULL(rda.is_procede,0) = 0
		AND mpd.POLICY_SOURCE ='GENIUS'
		AND mpd.source_key = 2
		;

UPDATE	rda
SET		rda.L10 = CASE WHEN rda.L01='AHC' THEN NULL
                       WHEN rda.L01='ALB' THEN STUFF(rda.L10, 4, 3, 'ZZZ')
					   WHEN rda.L01='ASC' AND aam.acct_cd ='70301'THEN  STUFF(rda.L10, 4, 3, 'ZZZ')
					   WHEN rda.L01='ASC' AND aam.mnr_ac_type = 'BNK' THEN CAST(gcam.SIFOIF AS VARCHAR(10)) COLLATE DATABASE_DEFAULT +'ZZZ'
			           ELSE rda.L10
			      END,
        rda.L02 =  'GLA'
FROM	EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT AS rda
		--INNER JOIN EDW_PREPROD.cognos.att_orig_curr AS aoc        ON aoc.old_be_id = rda.ORIG_ORIG_CURR_OID           AND aoc.end_date = '9999-12-31'
		INNER JOIN EDW_PREPROD.cognos.att_jrnl AS aj        ON aj.old_be_id = rda.JRNL_OID           AND aj.end_date = '9999-12-31'
		INNER JOIN EDW_PREPROD.cognos.att_acct_mstr AS aam        ON aam.old_be_id = rda.ACCT_MSTR_OID           AND aam.end_date = '9999-12-31'
		INNER JOIN EDW_PREPROD.cognos.att_txn_type AS at        ON at.old_be_id = rda.TXN_TYPE_OID           AND at.end_date = '9999-12-31'
		LEFT JOIN  (SELECT DISTINCT gcam.Sun6_accountcode,gcam.SIFOIF,gcam.L01 FROM Accounting.dbo.Genius_Cash_Account_Maping AS gcam )  AS gcam ON gcam.Sun6_accountcode = aam.acct_cd COLLATE DATABASE_DEFAULT
WHERE	rda.source_key = @source_key
		AND rda.accounting_period_date = @accounting_period_for_load
		AND (rda.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rda.accounting_period_date, rda.insert_datetime, @builds_count) = 1 )
		AND aj.jrnl_cd = '1'
		AND at.txn_type_cd = 'CSH'
		AND ISNULL(rda.is_procede,0) = 0
		AND rda.POLICY_SOURCE IN ( 'PREMIUM','GENIUS')
		AND rda.L01 IN ( 'ASC','ALB','AHC','AOZ')
		AND aam.mnr_ac_type = 'BNK'
		AND rda.L10 IS NOT NULL;
;

		UPDATE	rda
SET		rda.L10 =  CASE WHEN  rda.L10 LIKE 'SIF%'  THEN 'OIFZZZ'
	                    WHEN  rda.L10 LIKE 'OIF%'  THEN 'SIFZZZ'
						ELSE  rda.L10
			        END,
		rda.L02 =  'GLA'
FROM	EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT AS rda
		--INNER JOIN EDW_PREPROD.cognos.att_orig_curr AS aoc        ON aoc.old_be_id = rda.ORIG_ORIG_CURR_OID           AND aoc.end_date = '9999-12-31'
		INNER JOIN EDW_PREPROD.cognos.att_jrnl AS aj        ON aj.old_be_id = rda.JRNL_OID           AND aj.end_date = '9999-12-31'
		INNER JOIN EDW_PREPROD.cognos.att_acct_mstr AS aam        ON aam.old_be_id = rda.ACCT_MSTR_OID           AND aam.end_date = '9999-12-31'
		INNER JOIN EDW_PREPROD.cognos.att_txn_type AS at        ON at.old_be_id = rda.TXN_TYPE_OID           AND at.end_date = '9999-12-31'
		LEFT JOIN EDW_PREPROD..MAP_POLICY_DIRECT MPD ON MPD.BE_ID=rda.DIRECT_MSTR_PLCY_OID-- AND MPD.END_DATE='9999-12-31'
        LEFT JOIN EDW_PREPROD..ATT_PLCY_EDW APE ON APE.MSTR_PLCY_CD=MPD.MSTR_PLCY_CD   AND APE.END_DATE='9999-12-31'

WHERE	rda.source_key = @source_key
		AND rda.accounting_period_date = @accounting_period_for_load
		AND (rda.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rda.accounting_period_date, rda.insert_datetime, @builds_count) = 1 )
		AND aj.jrnl_cd = '1'
		AND at.txn_type_cd = 'CSH'
		AND ISNULL(rda.is_procede,0) = 0
		AND mpd.POLICY_SOURCE IN ( 'PREMIUM','GENIUS')
		AND mpd.source_key IN (2,5)
		AND rda.L01 =  'ASC'
		AND aam.ACCT_CD = '70301'--FOREIGN EXCHANGE GAIN/LOSS - REALIZED
		AND aam.mnr_ac_type = 'BNK'
		AND RIGHT(rda.TRANS_REF1,7) = '_INTFND'
		AND LEFT(rda.L10,3) =  APE.SIF_OIF;-- Interfund

END

-- Update L10 codes for L01 = AOZ (premium.map_L10)
	UPDATE rda
	SET L10 = ISNULL(lkp.L10, 'zzz') 
	FROM EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT  rda 
	JOIN EDW_PREPROD..MAP_POLICY_DIRECT mpd ON rda.DIRECT_MSTR_PLCY_OID = mpd.BE_ID
	LEFT JOIN DM_DataStandard.premium.map_L10 lkp ON  rda.l01 = lkp.l01 AND rda.l02 = lkp.l02 AND rda.l03 = lkp.L03 
			AND COALESCE(NULLIF(mpd.LOB_NAME,'Not classified at this level'),mpd.PLCY_LOB_NAME) COLLATE DATABASE_DEFAULT = lkp.LOB_NAME
	WHERE rda.accounting_period_date = @accounting_period_for_load 
	AND (rda.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rda.accounting_period_date, rda.insert_datetime, @builds_count) = 1 )
	AND rda.L01 = 'AOZ'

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

