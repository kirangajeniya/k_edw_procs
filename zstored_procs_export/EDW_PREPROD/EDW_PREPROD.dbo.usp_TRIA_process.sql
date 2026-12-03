-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_TRIA_process


CREATE   PROC [dbo].[usp_TRIA_process]   
 
AS

	SET NOCOUNT ON
	SET XACT_ABORT ON
 
 
	DECLARE @v_process_name VARCHAR(100) , -- sproc/process doing the work
	@v_source_name VARCHAR(75) , -- source of data
	@v_last_processed_audit_key BIGINT ,
	@v_max_audit_key BIGINT ,
	@v_max_external_event_id BIGINT,
	@v_checkpoint BIGINT ,
	@v_process_start_datetime DATETIME , -- run start time
	@v_process_end_datetime DATETIME , -- run end time
	@v_rows_processed BIGINT , -- rows inserted
	@v_data_datetime DATETIME , -- data processed up to
	@v_user_message VARCHAR(8000) ,
	@v_error INT ,
	@v_error_severity INT ,
	@currentyear INT = year(getdate())-1 ,
	
	@v_error_state INT, 
	@qry varchar(MAX), 
	@v_from VARCHAR(21), 
	@v_to VARCHAR(21) 

	SET @v_error = 0
	SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'        + OBJECT_NAME(@@PROCID)

	SET @v_rows_processed = 0
	SET @v_process_start_datetime = CURRENT_TIMESTAMP

	SELECT  @v_data_datetime = data_datetime,
	   @v_from = CONVERT(VARCHAR(19), data_datetime, 120),
	   @v_to = CONVERT(VARCHAR(19), GETDATE(), 120)
	FROM    etl.dbo.etl_controller
	WHERE   process_name = @v_process_name

BEGIN TRY
	--BEGIN TRANSACTION
 
  
  ---==================================================================
-- GET RISK DATA
 
  
  IF OBJECT_ID('tempdb..##T') IS NOT NULL
BEGIN
DROP TABLE  ##T
END
 IF OBJECT_ID('tempdb..##DE') IS NOT NULL
BEGIN
DROP TABLE ##DE
END
IF OBJECT_ID('tempdb..##TERRORALL') IS NOT NULL
BEGIN
DROP TABLE ##TERRORALL
END
IF OBJECT_ID('tempdb..##nonprogram') IS NOT NULL
BEGIN
DROP TABLE  ##nonprogram
END
 IF OBJECT_ID('tempdb..##TRIA_RISK') IS NOT NULL
BEGIN
DROP TABLE ##TRIA_RISK
END
 IF OBJECT_ID('tempdb..##TEMP_MPD') IS NOT NULL
BEGIN
DROP TABLE ##TEMP_MPD
END

 IF OBJECT_ID('tempdb..##ALL') IS NOT NULL
BEGIN
DROP TABLE  ##ALL
END

IF OBJECT_ID('tempdb..##P') IS NOT NULL
BEGIN
DROP TABLE  ##P
END
IF OBJECT_ID('tempdb..##TRIA_load') IS NOT NULL
BEGIN
DROP TABLE  ##TRIA_load
END
 IF OBJECT_ID('tempdb..##TT') IS NOT NULL
BEGIN
DROP TABLE  ##TT
END
 IF OBJECT_ID('tempdb..##X1') IS NOT NULL
BEGIN
DROP TABLE  ##X1
END
 

 

SELECT   
                                            PLCY_NBR ,
                                            INCEPT__1 INTO ##TEMP_MPD
                                     FROM   EDW_PREPROD.dbo.MAP_POLICY_DIRECT  
									 WHERE policy_source='Dragon' 
									 GROUP BY  PLCY_NBR ,
                                            INCEPT__1

											CREATE NONCLUSTERED INDEX indx_##TEMP_MPD
ON ##TEMP_MPD(PLCY_NBR)
INCLUDE (INCEPT__1)

;WITH    maxID
          AS ( SELECT   PolicyNumber ,
                        PolicyEffectiveDate ,
                        MAX(risk.FeedInternalId) FeedInternalId
               FROM     EDW_PREPROD.aorta.UsRiskProperty risk
                        INNER JOIN ##TEMP_MPD mpd ON risk.PolicyNumber = LEFT(mpd.PLCY_NBR,
                                                              LEN(risk.PolicyNumber))
                                            AND PolicyEffectiveDate = mpd.INCEPT__1
               WHERE    PremiumTerrorism <> 0
               GROUP BY PolicyNumber ,
                        PolicyEffectiveDate
             )
    SELECT  DISTINCT
            mpd.PLCY_NBR ,
            COUNT(DISTINCT risk.AddressLine1) CountEstablishments ,
            CASE WHEN SUM(PremiumTerrorism) > SUM(PremiumTotal)
                 THEN SUM(PremiumTotal)
                 ELSE SUM(PremiumTerrorism)
            END PremiumTerrorism ,
            YEAR(INCEPT__1) AS TERR_Year ,
            'UsRiskProperty' source
    INTO    ##TRIA_RISK
    FROM    EDW_PREPROD.aorta.UsRiskProperty risk
            INNER JOIN maxID ON maxID.FeedInternalId = risk.FeedInternalId
                                AND maxID.PolicyEffectiveDate = risk.PolicyEffectiveDate
                                AND maxID.PolicyNumber = risk.PolicyNumber
            INNER JOIN ##TEMP_MPD mpd ON risk.PolicyNumber = LEFT(mpd.PLCY_NBR,
                                                         LEN(risk.PolicyNumber))
                                AND risk.PolicyEffectiveDate = mpd.INCEPT__1
    WHERE   1 = 1
            AND PremiumTerrorism <> 0
    GROUP BY 
            mpd.[PLCY_NBR] ,        
            YEAR(INCEPT__1)
    UNION ALL
    SELECT  dpp.PLCY_NBR ,
            CONVERT(INT, 1) CountEstablishments ,
            TERRORISM_PREMIUM ,
            attp.UW__1 TERR_Year ,
            'POLICY_IMBR' source
    FROM    EDW_PREPROD.dbo.LOOKUP_DRAGON_POLICY_IMBR dpp
            LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW attp ON dpp.PLCY_NBR = attp.PLCY_NBR
    WHERE   TERRORISM_PREMIUM <> 0.00
    UNION ALL
    SELECT  dpp.PLCY_NBR ,
            CONVERT(INT, 1) CountEstablishments ,
            TOTAL_AW_TERROR_PREM ,
            attp.UW__1 TERR_Year ,
            'POLICY_PROPERTY' source
    FROM    EDW_PREPROD.dbo.LOOKUP_DRAGON_POLICY_PROPERTY dpp
            LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW attp ON dpp.PLCY_NBR = attp.PLCY_NBR
    WHERE   1 = 1
            AND PERIL_TERRORISM = 'Included'
            AND TOTAL_AW_TERROR_PREM <> 0
    ORDER BY 1;

----------


----CREATE TEMP TABLE for BRIAN NON PROGRAM DATA
--IF OBJECT_ID('Sandbox.dbo.tq_TRIA_BASE') IS   NULL
--BEGIN
--SELECT TOP 0
--        PLCY_NBR ,
--        INCEPT__1 effectivedate ,
--        mpd.EXP__1 expirydate ,
--		SUM(rs.PREMIUMUSD) Premium ,
--        SUM(rs.PREMIUMUSD) premiumterrorism ,
--        CONVERT(VARCHAR(25), NULL) subid ,
--        CONVERT(VARCHAR(25), NULL) SOURCE,
--		CONVERT(VARCHAR(10), NULL) TRIA_FLAG
--INTO    Sandbox.dbo.tq_TRIA_BASE
--FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
--        INNER JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs ON rs.DIRECT_MSTR_PLCY_OID = mpd.BE_ID
--WHERE   LEFT(PLCY_NBR, 9) = '0309-4091'
--GROUP BY PLCY_NBR ,
--        INCEPT__1 ,
--        mpd.EXP__1; 
--		END



----		SELECT * FROM Sandbox.dbo.tq_BASE
----TRUNCATE TABLE Sandbox.dbo.tq_TRIA_BASE


------- manually load brian data in TQ_TRIA_BASE
---------------
---- INSERT INTO Sandbox.dbo.tq_TRIA_BASE(PLCY_NBR, effectivedate, expirydate, Premium, premiumterrorism, subid, SOURCE, TRIA_FLAG)
 
----SELECT [Policy #],[Eff Date],[Exp Date],Premium,[TRIA PREMIUM],CAST(SUBID AS NUMERIC), 'Dragon',TRIA FROM  Sandbox.dbo.TRIA_Dragon

--SELECT DISTINCT   MPD.PLCY_NBR,  APE.INCEPT__1,ape.DR_SUBMISSIONID--,mpd.ASSRD_NAIC,MPd.INSRD_NAIC,APE.DR_PLCY_NBR,
--INTO ##T
--FROM EDW_PREPROD..ATT_PLCY_EDW APE  
--LEFT JOIN EDW_PREPROD..MAP_POLICY_DIRECT MPD ON APE.MSTR_PLCY_CD=MPD.MSTR_PLCY_CD  
--WHERE    APE.END_DATE='9999-12-31'  
----AND APE.DR_PLCY_NBR IS NOT NULL
----AND ASSMD_DIRECT_CD = 'D'
--GROUP BY MPD.PLCY_NBR,  APE.INCEPT__1,DR_SUBMISSIONID--,mpd.ASSRD_NAIC,MPd.INSRD_NAIC,APE.DR_PLCY_NBR,

--SELECT  t2.PLCY_NBR, B.effectivedate, B.subid, (Premium)Premium,(premiumterrorism)premiumterrorism
--INTO ##nonprogram
--FROM Sandbox.dbo.tq_TRIA_BASE B
--LEFT JOIN ##T T2 ON  t2.DR_SUBMISSIONID = B.subid --and T2.INCEPT__1=B.effectivedate
--where TRIA_FLAG='YES'
 
--- make one TERRORISM PREMIUM TABLE

SELECT plcy_NBR, premiumterrorism, source into ##TERRORALL FROM ##TRIA_RISK R   


		CREATE clustered INDEX PIndex
		ON ##TERRORALL (plcy_NBR)
---
--pull all premium and earnings for all policies

SELECT
--E.AdjAccountPeriod
LEFT(E.AdjAccountPeriod,4) AccountingYear
,E.[Policy Number]
,E.[Inception Date]
,E.[Expiry Date]
,E.[Product Department Code]
,E.[Product Department Name]
,E.PolicySubProduct
,E.RiskLocationState
,E.RiskLocationStateCode
--,REPLACE(REPLACE(REPLACE(mpd.ASSRD_LEGAL_NM, CHAR(13), ' '), CHAR(10), ' '), CHAR(9), ' ') AssuredLegalName 
,E.[Assured Name]
,E.TransactionInsurerCode
,E.TransactionInsurerName
,E.LOB_NAME
,E.TransactionASLOB
--,CONVERT(INT, 1) CountEstablishments
,      CASE WHEN TransactionASLOB IN ( '10', '20', '21' ) THEN '01'
             WHEN TransactionASLOB IN ( '51' ) THEN '05.1'
             WHEN TransactionASLOB IN ( '52' ) THEN '05.2'
             WHEN TransactionASLOB IN ( '80' ) THEN '08'
             WHEN TransactionASLOB IN ( '90' ) THEN '09'
             WHEN TransactionASLOB IN ( '170', '171', '172' ) THEN '17'
             WHEN TransactionASLOB IN ( '180', '181', '182' ) THEN '18'
             WHEN TransactionASLOB IN ( '270' ) THEN '27'
             ELSE 'N/A'
        END AS LineNumber
,   CASE WHEN TransactionASLOB IN ( '10', '20', '21', '51', '270' )
             THEN 'Table 1 - Property Coverage'
             WHEN TransactionASLOB IN ( '52', '170', '171', '172'
			 , '180', '181', '182'
			  )
             THEN 'Table 2 - Liability Coverage'
             WHEN TransactionASLOB IN ( '80', '90' )
             THEN 'Table 3 - Marine Coverage'
             ELSE 'N/A'
        END AS Exhibit
, SUM([Premium (USD)] ) [Tran Premium (USD)]
,SUM ([Earned Premium (USD)]) [Tran Earned Premium (USD)]
, SUM(E.[Ceded Premium (USD)] ) [Tran Ceded Premium (USD)]
,SUM (E.[Earned Ceded Premium (USD)]) [Tran Earned Ceded Premium (USD)]
,cast ( NULL AS BIT) AS TRIA_VALID
,CASE  WHEN   LOB_NAME='Allied World Cyber'  AND E.DRG_COVERAGE  NOT IN ('PROFSERV')
			 THEN  'Y' ELSE 'N'  END AS StandalonCyberPolicy,E.DRG_COVERAGE

INTO ##DE
 FROM  AW_EDW.legacy.darwin_earnings  E
 where AssumedDirectFlag='Direct'
 AND   LEFT(E.AdjAccountPeriod,4) <= @currentyear
 GROUP BY
 LEFT(E.AdjAccountPeriod,4) 
, E.[Policy Number]
,E.[Inception Date]
,E.[Expiry Date]
,E.[Product Department Code]
,E.[Product Department Name]
,E.RiskLocationState
,E.RiskLocationStateCode
--,REPLACE(REPLACE(REPLACE(mpd.ASSRD_LEGAL_NM, CHAR(13), ' '), CHAR(10), ' '), CHAR(9), ' ') AssuredLegalName 
,E.[Assured Name]
,E.TransactionInsurerCode
,E.TransactionInsurerName
,E.LOB_NAME
,E.TransactionASLOB
,E.PolicySubProduct,E.DRG_COVERAGE

DELETE FROM ##DE WHERE AccountingYear> @currentyear


          --ALTER TABLE ##DE ADD TRIA_VALID bit NULL

UPDATE ##DE SET TRIA_VALID =IIF(RiskLocationStateCode IN ( 'AB', 'ACT', 'AS', 'ASAM3', 'BC', 'BM', 'CN',
                               'CROI3', 'GG', 'GU', 'GUAM3', 'JE', 'JOHN3',
                               'LN', 'MARIT', 'MB', 'MISC', 'NB', 'NF', 'NL',
                               'NN', 'NNT', 'NS', 'NSW', 'NT', 'NU', 'NW',
                               'NZS', 'PE', 'PI', 'QB', 'QC', 'QND', 'QU',
                               'SA', 'SAA', 'SK', 'TAS', 'THOM3', 'UK',
                               'UKCHE', 'UKENG', 'UKGU', 'UKIM', 'UKIOM',
                               'UKIW', 'UKJE', 'UKLON', 'UKNI', 'UKSCO',
                               'UKWA', 'VIC', 'XX', 'YK', 'YT', 'YKN', 'ON'
							    ) OR LineNumber = 'N/A',0,1) 


		CREATE NONCLUSTERED INDEX  PIndex
		ON ##DE ([Policy Number])

	
-- Join with Terrorism
--DROP TABLE ##ALL

SELECT 
 E.AccountingYear
,E.[Policy Number]
,E.[Inception Date]
,E.[Expiry Date]
,E.[Product Department Code]
,E.[Product Department Name]
,E.PolicySubProduct
,E.RiskLocationState
,E.RiskLocationStateCode 
,E.[Assured Name]
,E.TransactionInsurerCode
,E.TransactionInsurerName
,E.LOB_NAME
,E.TransactionASLOB
,E.[Tran Premium (USD)]
,E.[Tran Ceded Premium (USD)]
,E.[Tran Earned Premium (USD)]
,E.[Tran Earned Ceded Premium (USD)]
,E.LineNumber
,E.Exhibit
,E.TRIA_VALID
, SUM( [Tran Premium (USD)] ) OVER(PARTITION BY E.[Policy Number],TRIA_VALID) [Pol Premium (USD)]
, SUM ([Tran Earned Premium (USD)]) OVER(PARTITION BY E.[Policy Number],TRIA_VALID)  [Pol Earned Premium (USD)]
,IIF(E.TRIA_VALID=0,null, T.premiumterrorism) premiumterrorism
,T.[Source] TRIADataSource
, CAST( E.[Tran Premium (USD)]	AS FLOAT)	  /	CAST(NULLIF(SUM( [Tran Premium (USD)] ) OVER(PARTITION BY E.[Policy Number],TRIA_VALID),0) AS FLOAT) [Premium Ratio]
--, CAST(E.[Tran Earned Premium (USD)]AS FLOAT) /	CAST(NULLIF(SUM ([Tran Earned Premium (USD)]) OVER(PARTITION BY E.[Policy Number],TRIA_VALID),0) AS FLOAT)  [Earned Premium Ratio]
,CAST(E.[Tran Earned Premium (USD)] AS FLOAT)/ CAST(NULLIF(SUM( [Tran Premium (USD)] ) OVER(PARTITION BY E.[Policy Number],TRIA_VALID),0) AS FLOAT)  [Earned Premium Ratio]
,StandalonCyberPolicy,E.DRG_COVERAGE
INTO ##ALL
FROM ##DE E
left join ##TERRORALL T on E.[Policy Number]=T.PLCY_NBR  COLLATE DATABASE_DEFAULT


 IF OBJECT_ID('tempdb..##TRIA_load') IS NOT NULL
BEGIN
DROP TABLE ##TRIA_load
END


--;with comb as (
SELECT
 [Policy Number]
 ,[Inception Date]
,[Expiry Date]
,REPLACE(REPLACE(REPLACE(mpd.ASSRD_LEGAL_NM, CHAR(13), ' '), CHAR(10), ' '), CHAR(9), ' ') AssuredLegalName
,TransactionInsurerCode
,TransactionInsurerName
,fein.INSURER_NAIC TransactionInsurerNAIC 
,fein.INSURER_FEIN TransactionInsurerFEIN 
,[Product Department Code]
,[Product Department Name]
,PolicySubProduct
,##ALL.LOB_NAME
,mpd.ASSRD_NAIC
,##all.RiskLocationStateCode Earning_RiskLocationStateCode
--,mpd.RISK_LOC_ST_CD Policy_RiskLocationState 
--,mpd.RISK_LOC_ST_NAME
,REPLACE(REPLACE(REPLACE(mpd.ASSRD_ADDR_1, CHAR(13), ' '), CHAR(10), ' '), CHAR(9), ' ') AssuredAddress1 
,REPLACE(REPLACE(REPLACE(REPLACE(mpd.ASSRD_ADDR_2, CHAR(13), ' '), CHAR(10), ' '), CHAR(9), ' '), 'Uncoded', '') AssuredAddress2 
,REPLACE(REPLACE(REPLACE(mpd.ASSRD_ADDR_3, CHAR(13), ' '), CHAR(10),' '), CHAR(9), ' ') AssuredCity 
,mpd.ASSRD_POSTAL_CD AssuredZip 
,C.County
,mpd.ASSRD_ST AssuredState 
,sd.OCCLimitUSD
,sd.AggLimitUSD
,TransactionASLOB
,Exhibit
,LineNumber 
,AccountingYear
,[Tran Ceded Premium (USD)]
,[Tran Earned Ceded Premium (USD)]
,[Tran Premium (USD)]
,[Pol Premium (USD)]
,[Tran Earned Premium (USD)]
,[Pol Earned Premium (USD)]
,PremiumTerrorism [POL TRIA Premium (USD)]
,TRIADataSource
,[Premium Ratio] 
,[Earned Premium Ratio]
,TRIA_VALID
, [Premium Ratio] * PremiumTerrorism AS  [TRAN TRIA Premium (USD)]
, [Earned Premium Ratio] * PremiumTerrorism AS [TRAN TRIA Earned Premium (USD)]
,CONVERT(INT, 1) CountEstablishments ,StandalonCyberPolicy
,MPD.PROD_CD,DRG_COVERAGE
into ##TRIA_load
FROM ##ALL 
LEFT JOIN EDW_PREPROD..MAP_POLICY_DIRECT MPD ON  policy_source='DRAGON' and MSTR_PLCY_1='$NOOID'
AND MPD.PLCY_NBR=[Policy Number] COLLATE DATABASE_DEFAULT
LEFT JOIN EDW_Staging.dbo.MAP_INSURER_FEIN fein ON fein.EDW_Code = TransactionInsurerCode COLLATE DATABASE_DEFAULT
LEFT JOIN (
	SELECT mpd.plcy_NBR, MAX(sd.OCC_LIMIT * sd.OCC_EXCH_RT) OCCLimitUSD 
	,  MAX(sd.AGG_LIAB_LIMIT * sd.AGG_LIAB_EXCH_RT) AggLimitUSD 
	 FROM EDW_PREPROD..MAP_POLICY_DIRECT MPD LEFT JOIN  EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW sd ON sd.BE_ID = mpd.BE_ID
	 GROUP BY mpd.PLCY_NBR
) sd ON SD.PLCY_NBR=mpd.PLCY_NBR
outer apply (SELECT top 1 * from EDW_PREPROD.dbo.DRG_MVD_DW_CITY_STATE_ZIP_COUNTY C where C.ZIP_CODE=mpd.ASSRD_POSTAL_CD order by COUNTY desc) C


	SELECT * INTO ##P FROM (
	SELECT  max( TRIADataSource)  OVER (PARTITION BY  [Inception Date], left( M.[Policy Number],  CHARINDEX('/',m.[Policy Number],0) -1))TRIADataSource -- if two subid's with different TRIA data source Policy has tria
	, LEFT( M.[Policy Number],  CHARINDEX('/',m.[Policy Number],0) -1) pol
	,  [Inception Date]
	, ROW_NUMBER() OVER (PARTITION BY LEFT( M.[Policy Number],  CHARINDEX('/',m.[Policy Number],0) -1) ORDER BY [Inception Date] desc) rw
	 FROM ##TRIA_load M 
	  --where [Policy Number] like '0308-3412%'
	) v
	WHERE v.rw =1


UPDATE  M SET TRIADataSource=P.TRIADataSource  FROM ##TRIA_load M  LEFT JOIN ##P P ON LEFT( M.[Policy Number],  CHARINDEX('/',m.[Policy Number],0) -1) =P.pol
WHERE  ISNULL(P.TRIADataSource,'') <> isnull(M.TRIADataSource,'')

UPDATE  ##TRIA_load SET TRIADataSource='HAS TRIA' WHERE TRIADataSource IS NOT null


		ALTER TABLE ##TRIA_load add [POL] varchar(20) null
        
		UPDATE  ##TRIA_load set pol =LEFT( [Policy Number], CHARINDEX('/',[Policy Number],0) -1)

		
		CREATE clustered INDEX PIndex
		ON ##TRIA_load (Pol, TransactionASLOB)

	 

SELECT  '10690'cocode,'01'linenumber,'1000000'tivtot into ##TT union all
SELECT  '16624','01','1000000' UNION ALL
SELECT  '19489','01','2000000' UNION ALL
SELECT  '22730','01','1000000' UNION ALL
SELECT  '24319','01','10000000' UNION ALL
SELECT  '10690','05.1','1000000' UNION ALL
SELECT  '16624','05.1','2000000' UNION ALL
SELECT  '19489','05.1','2000000' UNION ALL
SELECT  '22730','05.1','2000000' UNION ALL
SELECT  '24319','05.1','1000000' UNION ALL
SELECT  '10690','05.2','1000000' UNION ALL
SELECT  '16624','05.2','1000000' UNION ALL
SELECT  '19489','05.2','1000000' UNION ALL
SELECT  '22730','05.2','1000000' UNION ALL
SELECT  '24319','05.2','1000000' UNION all


SELECT  '10690','09','1000000' UNION ALL
SELECT  '16624','09','2000000' UNION ALL
SELECT  '19489','09','1000000' UNION ALL
SELECT  '22730','09','2000000' UNION ALL
SELECT  '24319','09','1000000' UNION ALL


SELECT  '10690','17','2000000' UNION ALL
SELECT  '16624','17','1000000' UNION ALL
SELECT  '19489','17','2000000' UNION ALL
SELECT  '22730','17','1000000' UNION ALL
SELECT  '24319','17','1500000' UNION ALL
SELECT  '10690','27','1000000' UNION ALL
SELECT  '16624','27','1000000' UNION ALL
SELECT  '19489','27','3000000' UNION ALL
SELECT  '22730','27','1000000' UNION ALL
SELECT  '24319','27','15000000' 

 
	;with v as(
		SELECT 
		M.AccountingYear as Year
	,	M.[Policy Number] 
	--,M.[Inception Date] AS [Effective Date]
	,M.TRIA_VALID
	,m.[Product Department Name]
	,M.LOB_NAME
	,m.PolicySubProduct
	,M.TransactionASLOB
	--,M.TransactionInsurerNAIC
	,M.TransactionInsurerNAIC COCODE 
	--,m.AssuredState
	,S.[State Code] as STABBR
	,M.Earning_RiskLocationStateCode
	--,M.AssuredLegalName
	--,m.TransactionInsurerCode
	--,TRIADataSource
	, CASE  LEFT(m.Exhibit, 7) 
		WHEN  'Table 1' THEN '1S'
		WHEN  'Table 2' THEN '2S'
		WHEN  'Table 3' THEN '3S'
	END as TableCode_Sum
	, CASE  LEFT(m.Exhibit, 7) 
		WHEN  'Table 1' THEN '1D'
		WHEN  'Table 2' THEN '2D'
		WHEN  'Table 3' THEN '3D'
	END as TableCode_Det

	,M.Exhibit
	,M.LineNumber

	 , IIF (  
	 
	  M.LOB_NAME LIKE '%E&O%' or M.PolicySubProduct like '%E&O%'  OR M.LOB_NAME LIKE '%ERROR%' or  M.[Product Department Name] LIKE '%E&O%' OR M.[Product Department Name] LIKE '%ERROR%'
	 --or ( M.TransactionASLOB in ('51','52') and (M.TRIADataSource IS NULL OR M.TRIA_VALID =0)  )
	 
	  or ( M.TransactionASLOB in ('172','171') and not (M.PolicySubProduct ='D&O' or M.[Product Department Name] like '%D&O%') and 
		
			( M.[Product Department Name] in 
				(
					'365Complete',
					'Allied-APA',
					'Benefit Plan Purchaser',
					'ICPL',
					'Investment Company Liability',
					'Management Liability',
					'Marriage & Family Therapists',
					'MEDIA-CM',
					'MEDIA-OCC',
					'Mental Health Counselors',
					'Privacy//101',
					'Privacy//403 Privacy Liability and Network Risk In',
					'Privacy//403SRVS1',
					'Privacy//403SRVS2',
					'Privacy//403SRVSPRO',
					'Public Officials Liability',
					'Scheduled Location Pollution Legal Liability',
					'School Board Leaders',
					'Social Workers'
				)
			  
				or	 M.[Product Department Name] like '%PROF LIAB%'  or	 M.[Product Department Name] like '%PROF Lines%' 
			)
		) 
		 	or m.LOB_NAME in (
					'APA Allied',
					'APA Marriage and Family Therapists',
					'APA Mental Health Counselors',
					'APA Psychologists',
					'APA Social Workers',
					'APA Students and Schools - Occurrence',
					'APA Social Workers',
					'PGU - Police Professional',
					'PGU - Public Officials Liability',
					'PGU - School Board Leaders',
					'Privacy403',
					'A&E Constructors Professional Excess',
					'A&E Constructors Professional Primary',
					'Architects & Engineers Professional Excess',
					'Architects & Engineers Professional Primary',
					'Tech404',
					'APR Muniplus Law Enforcement - Occurrence',
					'APR Muniplus Public Officials - Claims-Made',
					'APR SIR Educators - EPL - Occurrence',
					'APR SIR Educators Liability - Occurrence',
					'APR SIR Public Entities Educators Liability - Claims Made',
					'APR SIR Public Entities Educators Liability - Occurrence',
					'APR SIR Public Entities EPL - Claims Made',
					'APR SIR Public Entities EPL - Occurrence',
					'APR SIR Public Entities Law Enforcement - Occurrence',
					'APR SIR Public Entities Public Officials - Claims Made',
					'APR SIR Public Entities Public Officials - Occurrence',
					'APR SIR Public Officials - Claims Made',
					'APR SIR Public Officials - Occurrence',
					'APR SIR Public Officials EPL - Claims Made',
					'APR SIR Public Officials EPL - Occurrence',
					'APR SIR Public Officials Law Enforcement - Occurrence'
				)	
		 ,1,0) OutOfScopeFlag

	, IIF(M.TRIADataSource IS NULL OR M.TRIA_VALID =0,'No TRIA',  IIF(SUM(ISNULL(m.[TRAN TRIA Premium (USD)],0)) =0,'0 Charge','Charge')) [Description]

		, CASE WHEN M.TransactionInsurerCode = 'AWAU'
             THEN CASE WHEN admAWAU.StateCode IS NULL THEN
        -- not admitted so excess & surplus
                            'E'
                       ELSE 'L' -- licensed 
                  END
             WHEN  M.TransactionInsurerCode = 'NUIC'
             THEN CASE WHEN admNUIC.StateCode IS NULL THEN
        -- not admitted so excess & surplus
                            'E'
                       ELSE 'L' -- licensed 
                  END
             WHEN  M.TransactionInsurerCode = 'DNA'
             THEN CASE WHEN admDNA.StateCode IS NULL THEN
        -- not admitted so excess & surplus
                            'E'
                       ELSE 'L' -- licensed 
                  END
             WHEN  M.TransactionInsurerCode = 'DSI'
             THEN CASE WHEN admDSI.StateCode IS NULL THEN
        -- not admitted so excess & surplus
                            'E'
                       ELSE 'L' -- licensed 
                  END
             WHEN  M.TransactionInsurerCode = 'AWRE'
             THEN CASE WHEN admAWRE.StateCode IS NULL THEN
        -- not admitted so excess & surplus
                            'E'
                       ELSE 'L' -- licensed 
                  END
        END COTYPE 
		,AssuredZip as ZIP 
		 , CASE WHEN m.LOB_NAME LIKE '%package%'  or M.PolicySubProduct='Programs' THEN '02'
             WHEN m.[Product Department Name] = 'SME' THEN '03'
             ELSE '01'
        END POLCAT 
		, CASE WHEN LEFT(m.Exhibit, 7) = 'Table 1' THEN -- property 
                  '05' -- all property combined
             WHEN LEFT(m.Exhibit, 7) = 'Table 2'
             THEN CASE WHEN m.LOB_NAME IN ( 'APR Muniplus GL' ,
                       'APR Muniplus Law Enforcement - Claims Made' ,
                       'APR Muniplus Law Enforcement - Occurrence' ,
                       'APR Muniplus Public Officials - Claims-Made' ,
                       'BreweryPLUS General Liability' ,
					   'NFP Management Liability' ,
                       'Private Management Liability' ,
					   'Water Plus Primary General Liability' ,
					   'Winery Plus Primary General Liability'
					   )
                       THEN '01' -- Basic CGL
                       WHEN  m.LOB_NAME IN ( 'D&O' ,
                       'D&O Healthcare' ,
                       'D&O Side A Lead DIC' ,
                       'Directors & Officers Excess' ,
                       'Directors & Officers Primary' ,
                       'Healthcare D&O Broad Form' ,
					   'Side A Primary'
					   )
					   THEN '05' -- D&O
					   WHEN  m.LOB_NAME = 'Side A Excess' 
					   THEN '04' -- Umbrella / Excess
                       WHEN  m.LOB_NAME IN ( 'Water Plus Errors & Omissions' ,
					   'Winery Plus Errors & Omissions' 
					   ) 
					   THEN '06' -- Other
                       
                  END
             ELSE 'XXX' -- not needed for table 3
        END COVERAGE 
        ,'N' AS IND_CODE_TYPE
		,CASE 
		WHEN LEFT(M.ASSRD_NAIC, 2) IN ('32','33') THEN '31'
		WHEN LEFT(m.ASSRD_NAIC, 2) IN ('45') THEN '44'
		WHEN LEFT(m.ASSRD_NAIC, 2) IN ('49') THEN '48'
		WHEN LEFT(m.ASSRD_NAIC, 2) IN ('Un') THEN '81' -- Uncoded = Other services
		ELSE LEFT(m.ASSRD_NAIC, 2) END AS CODE

		 ,
		-- case WHEN LEFT(M.Exhibit, 7) <> 'Table 1' THEN 'XXX'
		--ELSE 
        CASE WHEN  MAX(M.OCCLimitUSD)   < 500000 THEN 'A'
             when  MAX(M.OCCLimitUSD) <= 999999 THEN 'B'
             WHEN  MAX(M.OCCLimitUSD) <= 4999999 THEN 'C'
             WHEN MAX(M.OCCLimitUSD) <= 19999999 THEN 'D'
             WHEN MAX(M.OCCLimitUSD) <= 99999999 THEN 'E'
             ELSE 'F'
      --  END 
		END 
		LIMITSE   -- update to use MAX of OCC or AGG
,	
--case WHEN LEFT(m.Exhibit, 7) <> 'Table 1' THEN 'XXX'
--		ELSE 
        CASE WHEN  MAX(M.OCCLimitUSD)   < 500000 THEN 'A'
             when  MAX(M.OCCLimitUSD) <= 999999 THEN 'B'
             WHEN  MAX(M.OCCLimitUSD) <= 4999999 THEN 'C'
             WHEN MAX(M.OCCLimitUSD) <= 19999999 THEN 'D'
             WHEN MAX(M.OCCLimitUSD) <= 99999999 THEN 'E'
			 ELSE 'F'
        END 
		--end
		 LIMITSF  -- update to use MAX of OCC or AGG

	,   iif(M.TRIADataSource IS NULL OR M.TRIA_VALID =0,'05','03')	POLTYPE -- 03 with Terrorism and 05 without terrorism 
    ,   iif(M.TRIADataSource IS NULL OR M.TRIA_VALID =0,'D','A')  COVTYPE -- only set to A if TRIA otherwise set to D

	--,CASE WHEN LEFT(M.Exhibit, 7) = 'Table 1' THEN 
 --       SUM(CountEstablishments) 
	--	ELSE SUM(0)
	--	END 
	--	AS ESTNUM 
	--,count(distinct [Policy Number]) as POLNUM
	,	 SUM([TRAN TRIA Premium (USD)])PRWTERR
	,    SUM(M.[Tran Premium (USD)]) PRWTOT 
	,	SUM([TRAN TRIA Earned Premium (USD)]) PRETERR
	,	SUM([TRAN Earned Premium (USD)]) PRETOT
	,    SUM(M.[Tran Ceded Premium (USD)]) GREINSPREM 
     ,  MAX(IIF(M.TRIADataSource IS NULL OR M.TRIA_VALID =0, M.OCCLimitUSD,0))  TIVTERR 
     ,  MAX(M.OCCLimitUSD)  TIVTOT 
	 
	--,SUM(iif(AccountingYear='@currentyear', isnull(M.[Tran Premium (USD)],0) ,0))  [Tran Premium (USD) @currentyear]
	--,SUM(iif(AccountingYear='@currentyear', isnull(M.[Tran Earned Premium (USD)],0) ,0))  [Tran Earned Premium (USD) @currentyear]
	--,SUM(iif(AccountingYear='@currentyear', isnull(M.[Ceded Premium (USD)],0) ,0))  [Tran Ceded Premium (USD) @currentyear]
	--,SUM(iif(AccountingYear='@currentyear', isnull(M.[Earned Ceded Premium (USD)],0) ,0))  [Tran Ceded Earned Premium (USD) @currentyear]

	--,SUM(iif(AccountingYear='@currentyear', isnull(m.[TRAN TRIA Premium (USD)],0) ,0)) [TRAN TRIA Premium (USD) @currentyear]
	--,SUM(iif(AccountingYear='@currentyear', isnull(M.[TRAN TRIA Earned Premium (USD)],0) ,0)) [TRAN TRIA Earned Premium (USD) @currentyear]

	,MAX( M.OCCLimitUSD)  OCCLimitUSD
	,MAX( M.AggLimitUSD)   AggLimitUSD
	,StandalonCyberPolicy,M.[Product Department Code],M.PROD_CD
		,M.DRG_COVERAGE
	--,ROW_NUMBER() OVER (PARTITION BY  M.[Policy Number] ORDER by IIF(M.TRIADataSource IS NULL OR M.TRIA_VALID =0,0,1) DESC,   SUM(M.[Tran Premium (USD)]) DESC,M.LineNumber ) limitrow -- only pull the limit on one aslob with the highest premium
	 FROM ##TRIA_load M
	 left join EDW_PREPROD..LOOKUP_POLICY_STATE S on M.AssuredState=S.[State Name]
	    LEFT OUTER JOIN ( SELECT    'AWAU' AS TransactionInsurerCode ,
                                    [State Code] StateCode
                          FROM      EDW_PREPROD.dbo.LOOKUP_STAT_ADMITTED_STATES_NEW admAWAU
                          WHERE     admAWAU.AWAU = 'YES'
                        ) admAWAU ON admAWAU.TransactionInsurerCode = M.TransactionInsurerCode
                                     AND admAWAU.StateCode = M.Earning_RiskLocationStateCode collate database_default
        LEFT OUTER JOIN ( SELECT    'NUIC' AS TransactionInsurerCode ,
                                    [State Code] StateCode
                          FROM      EDW_PREPROD.dbo.LOOKUP_STAT_ADMITTED_STATES_NEW admNUIC
                          WHERE     admNUIC.NUIC = 'YES'
                        ) admNUIC ON admNUIC.TransactionInsurerCode =  M.TransactionInsurerCode
                                     AND admNUIC.StateCode =M.Earning_RiskLocationStateCode collate database_default
        LEFT OUTER JOIN ( SELECT    'DSI' AS TransactionInsurerCode ,
                                    [admDSI].[State Code] StateCode
                          FROM      EDW_PREPROD.dbo.LOOKUP_STAT_ADMITTED_STATES_NEW admDSI
                          WHERE     admDSI.DSI = 'YES'
                        ) admDSI ON admDSI.TransactionInsurerCode =  M.TransactionInsurerCode
                                    AND admDSI.StateCode = M.Earning_RiskLocationStateCode collate database_default
        LEFT OUTER JOIN ( SELECT    'DNA' AS TransactionInsurerCode ,
                                    [State Code] StateCode
                          FROM      EDW_PREPROD.dbo.LOOKUP_STAT_ADMITTED_STATES_NEW admDNA
                          WHERE     admDNA.DNA = 'YES'
                        ) admDNA ON admDNA.TransactionInsurerCode =  M.TransactionInsurerCode 
                                    AND admDNA.StateCode = M.Earning_RiskLocationStateCode collate database_default
        LEFT OUTER JOIN ( SELECT    'AWRE' AS TransactionInsurerCode ,
                                    [admAWRE].[State Code] StateCode
                          FROM      EDW_PREPROD.dbo.LOOKUP_STAT_ADMITTED_STATES_NEW admAWRE
                          WHERE     admAWRE.AWRE = 'YES'
                        ) admAWRE ON admAWRE.TransactionInsurerCode =  M.TransactionInsurerCode
                                     AND admAWRE.StateCode = M.Earning_RiskLocationStateCode collate database_default

		WHERE 1=1
		--and M.LOB_NAME='APR Muniplus Law Enforcement - Occurrence'
		AND accountingyear=@currentyear
		and   m.TransactionASLOB in (
		 '10','20','51','52','171','172', '180','181','182','270','90'
	 )
	 and M.Earning_RiskLocationStateCode in (
	 'AK','AL','AR','AZ','CA','CO','CT','DE','FL','GA','HI','IA','ID','IL','IN','KS','KY',
'LA','MA','MD','ME','MI','MN','MO','MS','MT','NC','ND','NE','NH','NJ','NM','NV','NY','OH','OK',
'OR','PA','RI','SC','SD','TN','TX','UT','VA','VT','WA','WI','WV','WY','DC','USA48')
	 group by	M.[Policy Number] ,
	 	M.AccountingYear
	,M.TRIA_VALID
	,m.[Product Department Name]
	,M.LOB_NAME
	,m.PolicySubProduct
	,M.TransactionASLOB
	,M.TransactionInsurerNAIC  
	,m.AssuredState  
	,S.[State Code]
	,M.Earning_RiskLocationStateCode
	,M.Exhibit
	,M.LineNumber
	,M.TRIADataSource
	 , IIF (  
	  M.LOB_NAME LIKE '%E&O%'or M.PolicySubProduct like '%E&O%' OR M.LOB_NAME LIKE '%ERROR%' or  M.[Product Department Name] LIKE '%E&O%' OR M.[Product Department Name] LIKE '%ERROR%'
	-- or ( M.TransactionASLOB in ('51','52') and (M.TRIADataSource IS NULL OR M.TRIA_VALID =0)  )
	 
	  or ( M.TransactionASLOB in ('172','171') and not (M.PolicySubProduct ='D&O' or M.[Product Department Name] like '%D&O%') and 
		
			( M.[Product Department Name] in 
				(
					'365Complete',
					'Allied-APA',
					'Benefit Plan Purchaser',
					'ICPL',
					'Investment Company Liability',
					'Management Liability',
					'Marriage & Family Therapists',
					'MEDIA-CM',
					'MEDIA-OCC',
					'Mental Health Counselors',
					'Privacy//101',
					'Privacy//403 Privacy Liability and Network Risk In',
					'Privacy//403SRVS1',
					'Privacy//403SRVS2',
					'Privacy//403SRVSPRO',
					'Public Officials Liability',
					'Scheduled Location Pollution Legal Liability',
					'School Board Leaders',
					'Social Workers'
				)  
				  
				or	 M.[Product Department Name] like '%PROF LIAB%'  or	 M.[Product Department Name] like '%PROF Lines%' 
			)
		)
			or m.LOB_NAME in (
					'APA Allied',
					'APA Marriage and Family Therapists',
					'APA Mental Health Counselors',
					'APA Psychologists',
					'APA Social Workers',
					'APA Students and Schools - Occurrence',
					'APA Social Workers',
					'PGU - Police Professional',
					'PGU - Public Officials Liability',
					'PGU - School Board Leaders',
					'Privacy403',
					'A&E Constructors Professional Excess',
					'A&E Constructors Professional Primary',
					'Architects & Engineers Professional Excess',
					'Architects & Engineers Professional Primary',
					'Tech404',
					'APR Muniplus Law Enforcement - Occurrence',
					'APR Muniplus Public Officials - Claims-Made',
					'APR SIR Educators - EPL - Occurrence',
					'APR SIR Educators Liability - Occurrence',
					'APR SIR Public Entities Educators Liability - Claims Made',
					'APR SIR Public Entities Educators Liability - Occurrence',
					'APR SIR Public Entities EPL - Claims Made',
					'APR SIR Public Entities EPL - Occurrence',
					'APR SIR Public Entities Law Enforcement - Occurrence',
					'APR SIR Public Entities Public Officials - Claims Made',
					'APR SIR Public Entities Public Officials - Occurrence',
					'APR SIR Public Officials - Claims Made',
					'APR SIR Public Officials - Occurrence',
					'APR SIR Public Officials EPL - Claims Made',
					'APR SIR Public Officials EPL - Occurrence',
					'APR SIR Public Officials Law Enforcement - Occurrence'
				) 
		 
		 ,1,0) 
		, CASE WHEN M.TransactionInsurerCode = 'AWAU'
             THEN CASE WHEN admAWAU.StateCode IS NULL THEN
        -- not admitted so excess & surplus
                            'E'
                       ELSE 'L' -- licensed 
                  END
             WHEN  M.TransactionInsurerCode = 'NUIC'
             THEN CASE WHEN admNUIC.StateCode IS NULL THEN
        -- not admitted so excess & surplus
                            'E'
                       ELSE 'L' -- licensed 
                  END
             WHEN  M.TransactionInsurerCode = 'DNA'
             THEN CASE WHEN admDNA.StateCode IS NULL THEN
        -- not admitted so excess & surplus
                            'E'
                       ELSE 'L' -- licensed 
                  END
             WHEN  M.TransactionInsurerCode = 'DSI'
             THEN CASE WHEN admDSI.StateCode IS NULL THEN
        -- not admitted so excess & surplus
                            'E'
                       ELSE 'L' -- licensed 
                  END
             WHEN  M.TransactionInsurerCode = 'AWRE'
             THEN CASE WHEN admAWRE.StateCode IS NULL THEN
        -- not admitted so excess & surplus
                            'E'
                       ELSE 'L' -- licensed 
                  END
        END  
		,AssuredZip  
		 , CASE WHEN m.LOB_NAME LIKE '%package%' THEN '02'
             WHEN m.[Product Department Name] = 'SME' THEN '03'
             ELSE '01'
        END  
		, CASE WHEN LEFT(m.Exhibit, 7) = 'Table 1' THEN -- property 
                  '05' -- all property combined
             WHEN LEFT(m.Exhibit, 7) = 'Table 2'
             THEN CASE WHEN m.LOB_NAME IN ( 'APR Muniplus GL' ,
                       'APR Muniplus Law Enforcement - Claims Made' ,
                       'APR Muniplus Law Enforcement - Occurrence' ,
                       'APR Muniplus Public Officials - Claims-Made' ,
                       'BreweryPLUS General Liability' ,
					   'NFP Management Liability' ,
                       'Private Management Liability' ,
					   'Water Plus Primary General Liability' ,
					   'Winery Plus Primary General Liability'
					   )
                       THEN '01' -- Basic CGL
                       WHEN  m.LOB_NAME IN ( 'D&O' ,
                       'D&O Healthcare' ,
                       'D&O Side A Lead DIC' ,
                       'Directors & Officers Excess' ,
                       'Directors & Officers Primary' ,
                       'Healthcare D&O Broad Form' ,
					   'Side A Primary'
					   )
					   THEN '05' -- D&O
					   WHEN  m.LOB_NAME = 'Side A Excess' 
					   THEN '04' -- Umbrella / Excess
                       WHEN  m.LOB_NAME IN ( 'Water Plus Errors & Omissions' ,
					   'Winery Plus Errors & Omissions' 
					   ) 
					   THEN '06' -- Other
                       
                  END
             ELSE 'XXX' -- not needed for table 3
        END  
		,CASE 
		WHEN LEFT(M.ASSRD_NAIC, 2) IN ('32','33') THEN '31'
		WHEN LEFT(m.ASSRD_NAIC, 2) IN ('45') THEN '44'
		WHEN LEFT(m.ASSRD_NAIC, 2) IN ('49') THEN '48'
		WHEN LEFT(m.ASSRD_NAIC, 2) IN ('Un') THEN '81' -- Uncoded = Other services
		ELSE LEFT(m.ASSRD_NAIC, 2) END 

	
	,   iif(M.TRIA_VALID=1,'03','05')	 -- 03 with Terrorism and 05 without terrorism 
    ,   iif(M.TRIA_VALID=1,'A','D')   -- only set to A if TRIA otherwise set to D
	,StandalonCyberPolicy,PROD_CD,M.[Product Department Code],M.DRG_COVERAGE
	)

	SELECT
	V.*
	,iif(V.TIVTERR=0  and [Description]  in( '0 Charge','Charge')   ,T.tivtot,V.TIVTERR) TIVTERR_NEW
	,iif(V.TIVTOT=0,T.tivtot,V.TIVTOT) TIVTOT_NEW
	--, IIF(limitrow=1,TIVTERR,0) TIVTERR_Final
	--, IIF(limitrow=1,v.TIVTOT,0)  TIVTOT_Final
	into ##X1
	 FROM V
	 left join ##TT T on V.COCODE= T.cocode collate Latin1_General_CI_AI and V.LineNumber=T.linenumber collate Latin1_General_CI_AI
	where not  ( v.TIVTOT = 0 and v.PRWTOT = 0 and v.PRETOT = 0)


	 
-- IF OBJECT_ID('dbo.TRIA_Data') IS NOT NULL
--BEGIN 
--DROP TABLE dbo.TRIA_Data
--END
DELETE FROM dbo.TRIA_Data WHERE Year = @currentyear
INSERT INTO dbo.TRIA_Data
(
    Year,
    [Policy Number],
    TRIA_VALID,
    [Product Department Name],
    LOB_NAME,
    PolicySubProduct,
    TransactionASLOB,
    COCODE,
    STABBR,
    Earning_RiskLocationStateCode,
    TableCode_Sum,
    TableCode_Det,
    Exhibit,
    LineNumber,
    OutOfScopeFlag,
    Description,
    COTYPE,
    ZIP,
    POLCAT,
    COVERAGE,
    IND_CODE_TYPE,
    CODE,
    LIMITSE,
    LIMITSF,
    POLTYPE,
    COVTYPE,
    PRWTERR,
    PRWTOT,
    PRETERR,
    PRETOT,
    GREINSPREM,
    TIVTERR,
    TIVTOT,
    OCCLimitUSD,
    AggLimitUSD,
    StandalonCyberPolicy,
	DRG_COVERAGE,
    TIVTERR_NEW,
    TIVTOT_NEW,
    [Effective Date],
    [Expiration Date],
	[Is Cyber Policy as Part of Package Policy? Y or N]
)
SELECT X1.Year,
       X1.[Policy Number],
       X1.TRIA_VALID,
       X1.[Product Department Name],
       X1.LOB_NAME,
       X1.PolicySubProduct,
       X1.TransactionASLOB,
       X1.COCODE,
       X1.STABBR,
       X1.Earning_RiskLocationStateCode,
       X1.TableCode_Sum,
       X1.TableCode_Det,
       X1.Exhibit,
       X1.LineNumber,
       X1.OutOfScopeFlag,
       X1.Description,
       X1.COTYPE,
       X1.ZIP,
       X1.POLCAT,
       X1.COVERAGE,
       X1.IND_CODE_TYPE,
       X1.CODE,
       X1.LIMITSE,
       X1.LIMITSF,
       X1.POLTYPE,
       X1.COVTYPE,
       X1.PRWTERR,
       X1.PRWTOT,
       X1.PRETERR,
       X1.PRETOT,
       X1.GREINSPREM,
       X1.TIVTERR,
       X1.TIVTOT,
       X1.OCCLimitUSD,
       X1.AggLimitUSD,
       X1.StandalonCyberPolicy,
	   x1.DRG_COVERAGE,
       X1.TIVTERR_NEW,
       X1.TIVTOT_NEW,
       att_plcy.INCEPT__1 AS [Effective Date],
       att_plcy.EXP__1 AS [Expiration Date],
	   CASE WHEN
		X1.prod_CD in ('ACOUS','MMPKG','TECHPRIV403SRVSPRO','TECHPRIVACY403','TECHPRIVACY403SRVS1','TECHPRIVACY403SRVS2','TECHTONIC5.0','TECHV2','FIREPKG','PRIVACY101','IAEO','PRO') 
		AND x1.DRG_COVERAGE in ('PRIVACY','NETWORK','MEDIA','1STPARTY','E&O')
	   THEN 'Y' ELSE 'N'END as [Is Cyber Policy as Part of Package Policy? Y or N]
--INTO dbo.TRIA_Data
FROM ##X1 X1
    LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW AS att_plcy
        ON att_plcy.PLCY_NBR = X1.[Policy Number] COLLATE DATABASE_DEFAULT;

--IF OBJECT_ID('dbo.TRIA_Data_ded') IS NOT NULL
--BEGIN 
----DELETE FROM dbo.TRIA_Data_ded WHERE Year = @currentyear
--DROP TABLE TRIA_Data_ded
--END
DELETE FROM dbo.TRIA_Data_ded WHERE Year = @currentyear
INSERT INTO dbo.TRIA_Data_ded
(
    Year,
    [Policy Number],
    TRIA_VALID,
    [Product Department Name],
    LOB_NAME,
    PolicySubProduct,
    TransactionASLOB,
    COCODE,
    STABBR,
    Earning_RiskLocationStateCode,
    TableCode_Sum,
    TableCode_Det,
    Exhibit,
    LineNumber,
    OutOfScopeFlag,
    Description,
    COTYPE,
    ZIP,
    POLCAT,
    COVERAGE,
    IND_CODE_TYPE,
    CODE,
    LIMITSE,
    LIMITSF,
    POLTYPE,
    COVTYPE,
    PRWTERR,
    PRWTOT,
    PRETERR,
    PRETOT,
    GREINSPREM,
    TIVTERR,
    TIVTOT,
    OCCLimitUSD,
    AggLimitUSD,
    StandalonCyberPolicy,
	DRG_COVERAGE,
    TIVTERR_NEW,
    TIVTOT_NEW,
    [Effective Date],
    [Expiration Date],
    Ded,
	[Is Cyber Policy as Part of Package Policy? Y or N]
    --cyber_LOB
)
SELECT X1.Year,
       X1.[Policy Number],
       X1.TRIA_VALID,
       X1.[Product Department Name],
       X1.LOB_NAME,
       X1.PolicySubProduct,
       X1.TransactionASLOB,
       X1.COCODE,
       X1.STABBR,
       X1.Earning_RiskLocationStateCode,
       X1.TableCode_Sum,
       X1.TableCode_Det,
       X1.Exhibit,
       X1.LineNumber,
       X1.OutOfScopeFlag,
       X1.Description,
       X1.COTYPE,
       X1.ZIP,
       X1.POLCAT,
       X1.COVERAGE,
       X1.IND_CODE_TYPE,
       X1.CODE,
       X1.LIMITSE,
       X1.LIMITSF,
       X1.POLTYPE,
       X1.COVTYPE,
       X1.PRWTERR,
       X1.PRWTOT,
       X1.PRETERR,
       X1.PRETOT,
       X1.GREINSPREM,
       X1.TIVTERR,
       X1.TIVTOT,
       X1.OCCLIMITUSD,
       X1.AGGLIMITUSD,
       X1.StandalonCyberPolicy,
	   x1.DRG_COVERAGE,
       X1.TIVTERR_NEW,
       X1.TIVTOT_NEW,
       X1.[Effective Date],
       X1.[Expiration Date] ,
COALESCE( 
 NULLIF(CAST(a.SUBDED1 AS NUMERIC),0)
,NULLIF(CAST(a.SUBDED2 AS NUMERIC),0)
,NULLIF(CAST(a.SUBDED3 AS NUMERIC),0)
,NULLIF(CAST(a.SUBDED4 AS NUMERIC),0)
,NULLIF(CAST(a.SUBDED5 AS NUMERIC),0)
,NULLIF(CAST(a.SUBDED6 AS NUMERIC),0)
,NULLIF(CAST(a.SUBDED7 AS NUMERIC),0)
,NULLIF(CAST(a.SUBDED8 AS NUMERIC),0)
,NULLIF(CAST(a.SUBDED9 AS NUMERIC),0)
,NULLIF(CAST(a.SUBDED10 AS NUMERIC),0)
,NULLIF(CAST(a.SUBDED11 AS NUMERIC),0)
,NULLIF(CAST(a.SUBDED12 AS NUMERIC),0)
,NULLIF(CAST(a.SUBDED13 AS NUMERIC),0)
,NULLIF(CAST(a.SUBDED14 AS NUMERIC),0)
,NULLIF(CAST(a.SUBDED15 AS NUMERIC),0)
,NULLIF(CAST(a.SUBDED16 AS NUMERIC),0)
,NULLIF(CAST(a.SUBDED17 AS NUMERIC),0)
,NULLIF(CAST(a.SUBDED18 AS NUMERIC),0)
,NULLIF(CAST(a.SUBDED19 AS NUMERIC),0)
,NULLIF(CAST(a.SUBDED20 AS NUMERIC),0)
,NULLIF(CAST(a.SUBDED21 AS NUMERIC),0)
,NULLIF(CAST(a.SUBDED22 AS NUMERIC),0)
,NULLIF(CAST(a.SUBDED23 AS NUMERIC),0)
,NULLIF(CAST(a.SUBDED24 AS NUMERIC),0)
,NULLIF(CAST(a.SUBDED25 AS NUMERIC),0)
,NULLIF(CAST(a.SUBDED26 AS NUMERIC),0)
,NULLIF(CAST(a.SUBDED27 AS NUMERIC),0)
,NULLIF(CAST(a.SUBDED28 AS NUMERIC),0)
,NULLIF(CAST(a.SUBDED29 AS NUMERIC),0)
,NULLIF(CAST(a.SUBDED30 AS NUMERIC),0)
,NULLIF(CAST(a.SUBDED31 AS NUMERIC),0)
,NULLIF(CAST(a.SUBDED32 AS NUMERIC),0)
,NULLIF(CAST(a.SUBDED33 AS NUMERIC),0)
,NULLIF(CAST(a.SUBDED34 AS NUMERIC),0)
,NULLIF(CAST(a.SUBDED35 AS NUMERIC),0)
,NULLIF(CAST(a.SUBDED36 AS NUMERIC),0)
,NULLIF(CAST(a.SUBDED37 AS NUMERIC),0)
,NULLIF(CAST(a.SUBDED38 AS NUMERIC),0)
,NULLIF(CAST(a.SUBDED39 AS NUMERIC),0)
,NULLIF(CAST(a.SUBDED40 AS NUMERIC),0)
,NULLIF(CAST(a.SUBDED41 AS NUMERIC),0)
,NULLIF(CAST(a.SUBDED42 AS NUMERIC),0)
,NULLIF(CAST(a.SUBDED43 AS NUMERIC),0)
,NULLIF(CAST(a.SUBDED44 AS NUMERIC),0)
,NULLIF(CAST(a.SUBDED45 AS NUMERIC),0)
,NULLIF(CAST(a.SUBDED46 AS NUMERIC),0)
,NULLIF(CAST(a.SUBDED47 AS NUMERIC),0)
,NULLIF(CAST(a.SUBDED48 AS NUMERIC),0)
,NULLIF(CAST(a.SUBDED49 AS NUMERIC),0)
,NULLIF(CAST(a.SUBDED50 AS NUMERIC),0)
,NULLIF(CAST(a.SUBDED51 AS NUMERIC),0)
,NULLIF(CAST(a.SUBDED52 AS NUMERIC),0)
,NULLIF(CAST(a.SUBDED53 AS NUMERIC),0)
,NULLIF(CAST(a.SUBDED54 AS NUMERIC),0)
,NULLIF(CAST(a.SUBDED55 AS NUMERIC),0)
,NULLIF(CAST(a.SUBDED56 AS NUMERIC),0)
,NULLIF(CAST(a.SUBDED57 AS NUMERIC),0)
,NULLIF(CAST(a.SUBDED58 AS NUMERIC),0)
,NULLIF(CAST(a.SUBDED59 AS NUMERIC),0)
,NULLIF(CAST(a.SUBDED60 AS NUMERIC),0)) AS Ded,
[Is Cyber Policy as Part of Package Policy? Y or N]
--CASE WHEN X1.LOB_NAME LIKE '%Cyber%' THEN 'CYBER' ELSE NULL end AS   cyber_LOB
FROM dbo.TRIA_Data X1
LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as  A ON a.plcy_nbr = X1.[Policy Number] collate database_default

UPDATE EDW_PREPROD.dbo.TRIA_Data_ded SET [Is Cyber Policy as Part of Package Policy? Y or N] ='Y' WHERE ISNULL([Is Cyber Policy as Part of Package Policy? Y or N],'N') ='N' AND [Policy Number] IN (
SELECT [Policy Number] FROM EDW_PREPROD.dbo.TRIA_Data_ded N WHERE [Is Cyber Policy as Part of Package Policy? Y or N] ='Y')

UPDATE EDW_PREPROD.dbo.TRIA_Data_ded SET StandalonCyberPolicy ='Y' WHERE StandalonCyberPolicy ='N' AND [Policy Number] IN (
SELECT [Policy Number] FROM EDW_PREPROD.dbo.TRIA_Data_ded N WHERE StandalonCyberPolicy ='Y' )

UPDATE EDW_PREPROD.dbo.TRIA_Data_ded SET [Description] ='Charge' WHERE [Description] <>'Charge' AND [Policy Number] IN (
SELECT [Policy Number] FROM EDW_PREPROD.dbo.TRIA_Data_ded N WHERE [Description] ='Charge')
	 
	 --select v.*	,iif(V.TIVTOT=0,T.tivtot,V.TIVTOT) TIVTOT_NEW from ##X1 V
	 --	 left join ##TT T on V.COCODE= T.cocode  collate Latin1_General_CI_AI and V.LineNumber=T.linenumber collate Latin1_General_CI_AI
	 --	 where not ( v.TIVTOT = 0 and v.PRWTOT = 0)

	 --select distinct V.cocode,V.linenumber ,iif(V.TIVTOT=0,T.tivtot,V.TIVTOT) TIVTOT_NEW from ##X1 V
	 --	 left join ##TT T on V.COCODE= T.cocode and V.LineNumber=T.linenumber collate Latin1_General_CI_AI
	 --	 where not ( v.TIVTOT = 0 and v.PRWTOT = 0)
	 --	 and iif(V.TIVTOT=0,T.tivtot,V.TIVTOT) is NULL
         


------------------------------------------------------------------------------------------------------------------


--SELECT 
--	   [TableCode_Det] as TABLECODE
--	  ,[YEAR]
--      ,[COCODE]
--      ,[COTYPE]
--      ,[LineNumber] AS LOB
--      ,Earning_RiskLocationStateCode AS stabbr
--      ,[ZIP]
--      ,[POLCAT]
--      ,[COVERAGE]
--      ,[IND_CODE_TYPE]
--      ,[CODE]
--      ,[LIMITSE]
--      ,[LIMITSF]
--      ,[POLTYPE]
--      ,[COVTYPE]
--      ,COUNT(*) AS ESTNUM
--      ,ROUND(SUM(ISNULL([PRWTERR],0)),2) AS [PRWTERR]
--      ,SUM([PRWTOT]) AS [PRWTOT]
--      ,[TIVTERR_NEW] AS TIVTERR
--      ,[TIVTOT_NEW] AS TIVTOT
--  FROM EDW_PREPROD.dbo.TRIA_Data
--WHERE [COCODE] = '22730'

--GROUP BY
-- 	   [TableCode_Det]
--	  ,[YEAR]
--      ,[COCODE]
--      ,[COTYPE]
--      ,[LineNumber]
--      ,Earning_RiskLocationStateCode
--      ,[ZIP]
--      ,[POLCAT]
--      ,[COVERAGE]
--      ,[IND_CODE_TYPE]
--      ,[CODE]
--      ,[LIMITSE]
--      ,[LIMITSF]
--      ,[POLTYPE]
--      ,[COVTYPE]
--      ,[TIVTERR_NEW]
--      ,[TIVTOT_NEW]
--HAVING ROUND(SUM(ISNULL([PRWTERR],0)),2) <> 0 OR SUM([PRWTOT]) <> 0

 


  
  
      

	SET @v_rows_processed = ROWCOUNT_BIG()
	SET @v_last_processed_audit_key = SCOPE_IDENTITY()
	SET @v_max_audit_key = ISNULL(@v_last_processed_audit_key,@v_max_audit_key)

	SET @v_process_end_datetime = CURRENT_TIMESTAMP

	EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
		@pn_rows_processed = @v_rows_processed,
		@pn_max_external_event_id = @v_max_external_event_id,
		@pdt_data_datetime = @v_data_datetime,
		@pdt_process_start_datetime = @v_process_start_datetime,
		@pdt_process_end_datetime = @v_process_end_datetime,
		@pn_error_number = @v_error, @ps_comment = NULL,
	@pn_max_processed_event_id = @v_max_audit_key, 
	@ps_parameter=''

		--COMMIT TRANSACTION
	END TRY
	BEGIN CATCH
		IF @@TRANCOUNT > 0
		ROLLBACK TRANSACTION ;

		SET @v_process_end_datetime = CURRENT_TIMESTAMP
		SET @v_error = ERROR_NUMBER()
		SET @v_error_severity = ERROR_SEVERITY() ;
		SET @v_error_state = ERROR_STATE() ;

	SET @v_user_message = 'Error: Loading '  + @v_process_name
		+ ' data between event range '
		+ ISNULL(CAST(@v_from AS VARCHAR), 'NULL') + ' and '
		+ ISNULL(CAST(@v_to AS VARCHAR), 'NULL') + ' .'

	EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
		@pn_rows_processed = @v_rows_processed,
		@pdt_process_start_datetime = @v_process_start_datetime,
		@pdt_data_datetime = @v_data_datetime,
		@pdt_process_end_datetime = @v_process_end_datetime,
		@pn_error_number = @v_error, @ps_comment = @v_user_message,
		@pn_max_processed_event_id = @v_max_audit_key,
	@ps_parameter=''
		EXEC etl.dbo.insert_error_log @process_name = @v_process_name,
			@user_message = @v_user_message, @status = 0,
			@remedy = 'Contact DB-DW'
		SET @v_user_message = @v_user_message + ERROR_MESSAGE() ;
		RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

	END CATCH

  








