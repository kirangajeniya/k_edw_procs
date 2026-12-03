-- Database: IBNR
-- Schema: dbo
-- Procedure: sp_IBNR_Load_SunGL_Staging_IBNR_ALAE_Quarterly_OC

-- sp_IBNR_Load_SunGL_Staging_IBNR_ALAE_Quarterly_OC '2022006',0
CREATE PROC dbo.sp_IBNR_Load_SunGL_Staging_IBNR_ALAE_Quarterly_OC
	@Period_Current VARCHAR(7),
	@AdhocAllocationFlag BIT=0
AS 

	/*****************************************************************************
	**		Name:	dbo.sp_IBNR_Load_SunGL_Staging_IBNR_ALAE_Quarterly_OC
	**		Desc:	Build Sun Monthly Transaction table, build quarterly summary at detail level needed for SunGL
	**		Tables:  
	**			dbo.ALAE_Quarterly_SunGL_Staging
	**	 		dbo.IBNR_Quarterly_SunGL_Staging
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		05/29/2012	Gray Eastaugh	Initial Version
	**		12/16/2013	Gray Eastaugh	Addition of RiskLocationCountry
			03/12/2014	Gray Eastaugh	Addition of fields and data to support Lloyds (IBNR Phase 2)
	**		07/14/2014	Gray Eastaugh	Update to set CatCode to '' where it's uncoded or -9999
			09/22/2014	Gray Eastaugh	Update to pull change data from new source.
			01/16/2015	Gray Eastaugh	Fix for Bermuda re-org to not pull US loss picks, prevent non-usa companies from inserting ALAE
			01/19/2015  Gray Eastagh	Fix to insert ALAE for US entities only based on new map table map.transactioninsurer
			01/21/2015  Gray Eastagh	Update to include new field USACompany for AT folks to determine USA/ROW
			08/13/2015	Gray Eastaug	Update to include Stand-alone aww policy for AT
			11/05/2015	Gray Eastaugh	Update to include GL6 fields and Original currency
			2017-10-11	Gray Eastaugh	Added adhocallocationflag to run for late adjustments
			2020-11-23	Gray Eastaugh	Update to re-calc RPT Curr Changes for MBU='LYC', Lloyds
			2021-05-17	Pavan Modem	Update to re-calc RPT Curr Changes for MBU='LYC', Lloyds from 6 into 7
			2021-12-09 Masha Shtaveman FX on IBNR changes
			2022-06-12	Gray Eastaugh	Add AsiaPac reporting currency changes 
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
		
BEGIN

DECLARE @Period_Format VARCHAR(10)
SET @Period_Format=LEFT(@Period_Current,4) + '/' + RIGHT(@Period_Current,2)


-- Create tmp table to store for quarterly changes and ALAE
-- Create tmp table to store for quarterly changes and ALAE
SELECT 
	SunPeriod AS Period,
	PolicySource,
	SUM(GrossIBNRQtrChange) AS GrossIBNRChange_Total,
	SUM(CededIBNRQtrChange) AS CededIBNRChange_Total,
	T1.TransactionInsurerCode AS LegalEntity,
	CASE WHEN PolicySource='DRAGON' THEN FinProdGroup ELSE 'QTR IBNR ADJ' END AS [Description],
	CASE 
		WHEN AwwFlag='Y' AND MasterAffiliateFlag IN ('A','S') THEN AFFILIATE_GL_T1CODE 
		WHEN AwwFlag='Y' AND MasterAffiliateFlag='M' THEN Sun_T1_Code + 'M'
		ELSE Sun_T1_Code 
	END AS ANAL_T1,
	Sun_T2_Code AS ANAL_T2,
	AccidentYear,
	AssumedDirectFlag,
	CAST(CASE WHEN StateCode  IN ('-9999','Not classified at this level') THEN '' ELSE StateCode END AS VARCHAR(30)) AS StateCode ,
	TransactionASLOB,
	CASE WHEN AwwFlag='Y' AND MasterAffiliateFlag IN ('A','S')  THEN AFFILIATE_BRANCH_CD ELSE TransactionBranchCode END AS ANAL_T7,
	PolicyYear,
	TransactionICP,
	CASE WHEN CatCode IN ('-9999','Uncoded') OR CatCode IS NULL THEN '' ELSE  CATCODE END CatCode,
	RiskLocationCountry,
	CASE WHEN T1.TransactionInsurerCode IN ('AWAL','AWLL') THEN 1 ELSE 0 END AS LloydsFlag,	
	ISNULL(PropCasFlag,'Uncoded') AS PropCasFlag, 
	CASE WHEN OnShoreFlag IS NULL OR OnShoreFlag='Uncod' THEN 'Uncoded' ELSE OnShoreFlag END AS OnShoreFlag,
	ActuarialLob,
	CASE WHEN FinProdGroup IS NULL OR FinProdGroup='Uncoded' THEN NULL ELSE FinProdGroup END AS FinProdGroup,
	InsurerMap.USA AS  USACompany ,
	SUM(GrossIBNRQtrChangeOrigCur) AS GrossIBNRChange_Total_OrigCur,
	SUM(CededIBNRQtrChangeOrigCur) AS CededIBNRChange_Total_OrigCur,
	MBU,
	L01, 
	L02,
	L03,
	L04,
	L05,
	L06,
	L07,
	L08,
	L09,
	L10,
	GD1,
	OrigCurCode,
	GD8,
	AdhocAllocationFlag,
	T1.Rpt1CurCode,
	SUM(T1.GrossIBNRQtrChangeRpt1) AS GrossIBNRQtrChangeRpt1,
	SUM(T1.CededIBNRQtrChangeRpt1) AS CededIBNRQtrChangeRpt1
INTO 
	#tmpQuaterlyChanges
FROM
		IBNR.dbo.IBNR_History_Direct_Changes T1 INNER JOIN 
		IBNR.map.TransactionInsurer InsurerMap
			ON T1.TransactionInsurerCode=InsurerMap.TransactionInsurerCode
WHERE
	SunPeriod=@Period_Current	
	AND ISNULL(AdhocAllocationFlag,0)=@AdhocAllocationFlag
GROUP BY
	SunPeriod ,
	PolicySource,
	T1.TransactionInsurerCode,
	CASE WHEN PolicySource='DRAGON' THEN FinProdGroup ELSE 'QTR IBNR ADJ' END ,
	CASE 
		WHEN AwwFlag='Y' AND MasterAffiliateFlag IN ('A','S') THEN AFFILIATE_GL_T1CODE 
		WHEN AwwFlag='Y' AND MasterAffiliateFlag='M' THEN Sun_T1_Code + 'M'
	ELSE 
		Sun_T1_Code 
	END ,-- T1
	Sun_T2_Code ,
	AccidentYear,
	AssumedDirectFlag,
	CAST(CASE WHEN StateCode  IN ('-9999','Not classified at this level') THEN '' ELSE StateCode END AS VARCHAR(30)) ,
	TransactionASLOB,
	CASE WHEN AwwFlag='Y' AND MasterAffiliateFlag IN ('A','S')  THEN AFFILIATE_BRANCH_CD ELSE TransactionBranchCode END , --T7
	PolicyYear,
	TransactionICP,
	CASE WHEN CatCode IN ('-9999','Uncoded') OR CatCode IS NULL THEN '' ELSE  CATCODE END ,
	RiskLocationCountry,
	CASE WHEN T1.TransactionInsurerCode IN ('AWAL','AWLL') THEN 1 ELSE 0 END ,	
	ISNULL(PropCasFlag,'Uncoded') , 
	CASE WHEN OnShoreFlag IS NULL OR OnShoreFlag='Uncod' THEN 'Uncoded' ELSE OnShoreFlag END,
	ActuarialLob,
	CASE WHEN FinProdGroup IS NULL OR FinProdGroup='Uncoded' THEN NULL ELSE FinProdGroup END,
	InsurerMap.USA,
	MBU,
	L01, 
	L02,
	L03,
	L04,
	L05,
	L06,
	L07,
	L08,
	L09,
	L10,
	GD1,
	OrigCurCode,
	GD8,
	AdhocAllocationFlag,
	T1.Rpt1CurCode




DELETE IBNR.dbo.IBNR_Quarterly_SunGL_Staging WHERE Period=@Period_Current AND ISNULL(AdhocAllocationFlag,0)=@AdhocAllocationFlag

INSERT INTO	
	IBNR.dbo.IBNR_Quarterly_SunGL_Staging 
(
Period, PolicySource, GrossIBNRChange_Total, CededIBNRChange_Total, LegalEntity, [Description], ANAL_T1, ANAL_T2, AccidentYear, 
AssumedDirectFlag, StateCode, TransactionASLOB, ANAL_T7, PolicyYear, CATCODE, FinProdGroup, TransactionICP,RiskLocationCountry,
LloydsFlag,	PropCasFlag, OnShoreFlag, USACompany,
	GrossIBNRChange_Total_OrigCur,
	CededIBNRChange_Total_OrigCur,
	MBU,
	L01, 
	L02,
	L03,
	L04,
	L05,
	L06,
	L07,
	L08,
	L09,
	L10,
	GD1,
	OrigCurCode,
	GD8,
	AdhocAllocationFlag,
	Rpt1CurCode,
	GrossIBNRChange_Total_Rpt1,
	CededIBNRChange_Total_Rpt1
)

SELECT 
	Period,
	PolicySource,
	SUM(GrossIBNRChange_Total) as GrossIBNRChange_Total,
	SUM(CededIBNRChange_Total) as CededIBNRChange_Total,
	LegalEntity,
	[Description],
	ANAL_T1,
	ANAL_T2,
	AccidentYear,
	AssumedDirectFlag,
	CAST(CASE WHEN StateCode  in ('-9999','Not classified at this level') THEN '' ELSE StateCode END as VARCHAR(30)) as StateCode,
	TransactionASLOB,
	ANAL_T7,
	PolicyYear,
	ISNULL(CATCODE,'') as Catcode,
	FinProdGroup,
	TransactionICP,
	RiskLocationCountry,
	LloydsFlag,	
	PropCasFlag, 
	OnShoreFlag,
	USACompany,
	SUM(GrossIBNRChange_Total_OrigCur) AS GrossIBNRChange_Total_OrigCur,
	SUM(CededIBNRChange_Total_OrigCur) AS CededIBNRChange_Total_OrigCur,
	MBU,
	L01, 
	L02,
	L03,
	L04,
	L05,
	L06,
	L07,
	L08,
	L09,
	L10,
	GD1,
	OrigCurCode,
	GD8,
	AdhocAllocationFlag,
	Rpt1CurCode,
	SUM(GrossIBNRQtrChangeRpt1) as GrossIBNRQtrChangeRpt1,
	SUM(CededIBNRQtrChangeRpt1) as CededIBNRQtrChangeRpt1
FROM
	#tmpQuaterlyChanges
GROUP BY
	Period,
	PolicySource,
	LegalEntity,
	[Description],
	ANAL_T1,
	ANAL_T2,
	AccidentYear,
	AssumedDirectFlag,
	StateCode,
	TransactionASLOB,
	ANAL_T7,
	PolicyYear,
	ISNULL(CATCODE,''),
	FinProdGroup,
	TransactionICP,
	RiskLocationCountry,
	LloydsFlag,	
	PropCasFlag, 
	OnShoreFlag,
	USACompany,
	MBU,
	L01, 
	L02,
	L03,
	L04,
	L05,
	L06,
	L07,
	L08,
	L09,
	L10,
	GD1,
	OrigCurCode,
	GD8,
	AdhocAllocationFlag,
	Rpt1CurCode


DELETE IBNR.dbo.IBNR_Quarterly_SunGL_Staging where policysource is null and Period=@Period_Current
DELETE IBNR.dbo.IBNR_Quarterly_SunGL_Staging where Period=@Period_Current AND (GrossIBNRChange_Total=0 
	AND CededIBNRChange_Total=0 AND GrossIBNRChange_Total_OrigCur=0 AND CededIBNRChange_Total_OrigCur=0)
	AND ISNULL(GrossIBNRChange_Total_Rpt1,0)=0 AND ISNULL(CededIBNRChange_Total_Rpt1,0)=0


-------------------		
--- ALAE AMOUNT
-------------------
	SELECT
		CAST(@Period_Current as VARCHAR(10)) as Period,
		CAST(PolicySource as varchar(30)) as PolicySource,
		CAST(LegalEntity as VARCHAR(50)) as LegalEntity,
		CAST(CASE WHEN PolicySource='DRAGON' THEN FinProdGroup ELSE 'QTR IBNR ADJ' END as VARCHAR(30))  as [Description],
		CAST(ANAL_T1 as VARCHAR(30)) as ANAL_T1,
		CAST(ANAL_T2 as VARCHAR(30)) as ANAL_T2,
		CAST(AccidentYear as VARCHAR(10)) as AccidentYear,
		CAST(AssumedDirectFlag as VARCHAR(30)) as AssumedDirectFlag,
		CAST(StateCode as VARCHAR(30)) as StateCode,
		CAST(TransactionASLOB as VARCHAR(20)) as TransactionASLOB,
		CAST(ANAL_T7 as VARCHAR(30)) as ANAL_T7,
		CAST(PolicyYear as VARCHAR(10)) as PolicyYear,
		CAST(CATCODE as VARCHAR(30)) as CATCODE,
		CAST(FinProdGroup as VARCHAR(30)) as FinProdGroup,
		CAST(TransactionICP as VARCHAR(10)) as TransactionICP,
		CAST(GrossIBNRChange_Total as MONEY) as GrossIBNRChange_Total,
		CAST(CededIBNRChange_Total as MONEY) as CededIBNRChange_Total,
		CAST(0 as FLOAT) as ALAE_PCT,
		CAST(0 as MONEY) as GROSS_ALAE_AMT,
		CAST(0 as MONEY) as CEDED_ALAE_AMT,
		CAST(RiskLocationCountry as VARCHAR(100)) as RiskLocationCountry,
		CAST(LloydsFlag as SMALLINT) as LloydsFlag,
		CAST(OnShoreFlag as VARCHAR(10)) as OnShoreFlag,
		CAST(PropCasFlag as VARCHAR(10)) as PropCasFlag,
		ActuarialLob,
		USACompany,
		CAST(GrossIBNRChange_Total_OrigCur as MONEY) as GrossIBNRChange_Total_OrigCur,
		CAST(CededIBNRChange_Total_OrigCur as MONEY) as CededIBNRChange_Total_OrigCur,
		CAST(0 as MONEY) as GROSS_ALAE_AMT_OrigCur,
		CAST(0 as MONEY) as CEDED_ALAE_AMT_OrigCur,
		MBU,
		L01, 
		L02,
		L03,
		L04,
		L05,
		L06,
		L07,
		L08,
		L09,
		L10,
		GD1,
		OrigCurCode,
		GD8,
		AdhocAllocationFlag
	INTO
		#IBNR_WorkTable_Quarterly_ALAE
	FROM
		#tmpQuaterlyChanges T1 INNER JOIN
		IBNR.map.TransactionInsurer US_Insurer 
			ON T1.LegalEntity=US_Insurer.TransactionInsurerCode
	WHERE
		US_Insurer.USA=1

UPDATE 
	#IBNR_WorkTable_Quarterly_ALAE
SET
	ALAE_PCT=T2.LossPickALAEPercent
FROM
	#IBNR_WorkTable_Quarterly_ALAE T1 INNER JOIN
	IBNR.dbo.LossPick T2 ON
		T1.ANAL_T1=T2.LossPickT1Code collate database_default AND
		T1.ANAL_T2=T2.LossPickT2Code collate database_default AND
		T1.ANAL_T7=T2.LossPickT7Code collate database_default AND
		@Period_Format >= T2.LossPickStartPeriod AND
		@Period_Format <= T2.LossPickEndPeriod
WHERE
	LossPickSource='GENIUS' AND Period=@Period_Current
		
 -- Loss Picks for Genius US
UPDATE 
	#IBNR_WorkTable_Quarterly_ALAE
SET
	ALAE_PCT=T2.LossPickALAEPercent
FROM
	#IBNR_WorkTable_Quarterly_ALAE T1 INNER JOIN
	IBNR.dbo.LossPick T2 ON
		T1.ANAL_T1=T2.LossPickT1Code collate database_default AND
		T1.ANAL_T2=T2.LossPickT2Code collate database_default AND
		@Period_Format >= T2.LossPickStartPeriod AND
		@Period_Format <= T2.LossPickEndPeriod
WHERE
	LossPickSource='GENIUS US' AND Period=@Period_Current

 -- Loss Picks for Dragon
UPDATE 
	#IBNR_WorkTable_Quarterly_ALAE
SET
	ALAE_PCT=T2.LossPickALAEPercent
FROM
	#IBNR_WorkTable_Quarterly_ALAE T1 INNER JOIN
	IBNR.dbo.LossPick T2 ON
		T1.FinProdGroup=T2.LossPickFinProdGroup collate database_default AND
		@Period_Format >= T2.LossPickStartPeriod AND
		@Period_Format <= T2.LossPickEndPeriod
WHERE
	LossPickSource='DRAGON'  AND Period=@Period_Current		

		-- Canada specfic loss picks
		UPDATE 
			#IBNR_WorkTable_Quarterly_ALAE
		SET
			ALAE_PCT=T2.LossPickALAEPercent
		FROM
			#IBNR_WorkTable_Quarterly_ALAE T1 INNER JOIN
			IBNR.dbo.LossPick T2 ON
				T1.ActuarialLOB=T2.ActuarialLOB 
		WHERE
			LossPickSource='CANADA' AND
			@Period_Format >= T2.LossPickStartPeriod AND
			@Period_Format <= T2.LossPickEndPeriod

		-- Override specfic loss picks
		UPDATE 
			#IBNR_WorkTable_Quarterly_ALAE
		SET
			ALAE_PCT=T2.LossPickALAEPercent
		FROM
			#IBNR_WorkTable_Quarterly_ALAE T1 INNER JOIN
			IBNR.dbo.LossPick T2 ON
				T1.ActuarialLOB=T2.ActuarialLOB 
		WHERE
			LossPickSource='OVERRIDE' AND
			@Period_Format >= T2.LossPickStartPeriod AND
			@Period_Format <= T2.LossPickEndPeriod



UPDATE 
	#IBNR_WorkTable_Quarterly_ALAE
SET
	GROSS_ALAE_AMT=(ALAE_PCT * GrossIBNRChange_Total),
	CEDED_ALAE_AMT=(ALAE_PCT * CededIBNRChange_Total),
	GROSS_ALAE_AMT_OrigCur=(ALAE_PCT * GrossIBNRChange_Total_OrigCur),
	CEDED_ALAE_AMT_OrigCur=(ALAE_PCT * CededIBNRChange_Total_OrigCur)
WHERE 
	 Period=@Period_Current
	

DELETE IBNR.dbo.ALAE_Quarterly_SunGL_Staging WHERE Period=@Period_Current AND ISNULL(AdhocAllocationFlag,0)=@AdhocAllocationFlag

INSERT INTO
		IBNR.dbo.ALAE_Quarterly_SunGL_Staging
	(
	Period, PolicySource, LegalEntity, [Description], ANAL_T1, ANAL_T2, AccidentYear, 
	AssumedDirectFlag, StateCode, TransactionASLOB, ANAL_T7, PolicyYear, CATCODE, 
	FinProdGroup,TransactionICP, GROSS_ALAE_AMT, CEDED_ALAE_AMT, RiskLocationCountry,
	USACompany,
		GROSS_ALAE_AMT_OrigCur,
		CEDED_ALAE_AMT_OrigCur,
		MBU,
		L01, 
		L02,
		L03,
		L04,
		L05,
		L06,
		L07,
		L08,
		L09,
		L10,
		GD1,
		OrigCurCode,
		GD8,
		AdhocAllocationFlag
	)
	SELECT
		CAST(@Period_Current as VARCHAR(10)) as Period,
		CAST(PolicySource as varchar(30)) as PolicySource,
		CAST(LegalEntity as VARCHAR(50)) as LegalEntity,
		CAST(CASE WHEN PolicySource='DRAGON' THEN FinProdGroup ELSE 'QTR IBNR ADJ' END as VARCHAR(30))  as [Description],
		CAST(ANAL_T1 as VARCHAR(30)) as ANAL_T1,
		CAST(ANAL_T2 as VARCHAR(30)) as ANAL_T2,
		CAST(AccidentYear as VARCHAR(10)) as AccidentYear,
		CAST(AssumedDirectFlag as VARCHAR(30)) as AssumedDirectFlag,
		CAST(StateCode as VARCHAR(30)) as StateCode,
		CAST(TransactionASLOB as VARCHAR(20)) as TransactionASLOB,
		CAST(ANAL_T7 as VARCHAR(30)) as ANAL_T7,
		CAST(PolicyYear as VARCHAR(10)) as PolicyYear,
		CAST(ISNULL(CATCODE,'') as VARCHAR(30)) as CATCODE,
		CAST(FinProdGroup as VARCHAR(30)) as FinProdGroup,
		CAST(TransactionICP as VARCHAR(10)) as TransactionICP,
		CAST(SUM(GROSS_ALAE_AMT) as MONEY) as GROSS_ALAE_AMT,
		CAST(SUM(CEDED_ALAE_AMT) as MONEY) as CEDED_ALAE_AMT,
		CAST(RiskLocationCountry as VARCHAR(100)) as RiskLocationCountry,
		USACompany,
		CAST(SUM(GROSS_ALAE_AMT_OrigCur) as MONEY) as GROSS_ALAE_AMT_OrigCur,
		CAST(SUM(CEDED_ALAE_AMT_OrigCur) as MONEY) as CEDED_ALAE_AMT_OrigCur,
		MBU,
		L01, 
		L02,
		L03,
		L04,
		L05,
		L06,
		L07,
		L08,
		L09,
		L10,
		GD1,
		OrigCurCode,
		GD8,
		AdhocAllocationFlag
	FROM
		#IBNR_WorkTable_Quarterly_ALAE
	WHERE
		Period=@Period_Current
	GROUP BY
		PolicySource,
		LegalEntity,
		[Description],
		ANAL_T1,
		ANAL_T2,
		AccidentYear,
		AssumedDirectFlag,
		StateCode,
		TransactionASLOB,
		ANAL_T7,
		PolicyYear,
		CATCODE,
		FinProdGroup,
		TransactionICP,
		RiskLocationCountry,
		USACompany,
		MBU,
		L01, 
		L02,
		L03,
		L04,
		L05,
		L06,
		L07,
		L08,
		L09,
		L10,
		GD1,
		OrigCurCode,
		GD8,
		AdhocAllocationFlag
	HAVING 
		(SUM(GROSS_ALAE_AMT)<>0 OR SUM(CEDED_ALAE_AMT)<>0 OR SUM(GROSS_ALAE_AMT_OrigCur)<>0 OR SUM(CEDED_ALAE_AMT_OrigCur)<>0)






-- Lloyds Reporting Currency Update as per Lloyds Finance CCB-3937
	-- We need to get a 6 month blended rate for reprting currency 1 and 2
-- DECLARE @Period_Current VARCHAR(10)='2020006' DECLARE @Period_Format VARCHAR(10) SET @Period_Format=LEFT(@Period_Current,4) + '/' + RIGHT(@Period_Current,2)

	DECLARE @GBP_Rate FLOAT 
	DECLARE @SGD_Rate FLOAT 
	DECLARE @DateRangeStart VARCHAR(10)
	DECLARE @Divisor INT

	SELECT @DateRangeStart=CASE 
								WHEN RIGHT(@Period_Current,2)='12' THEN LEFT(@Period_Current,4) + '/07'
								WHEN RIGHT(@Period_Current,2)='06' THEN LEFT(@Period_Current,4) + '/01'
								WHEN RIGHT(@Period_Current,2) IN ('03','09') THEN LEFT(@Period_Current,4) + '/' + RIGHT(@Period_Current,2) -- If this a special adjustment just use current period FX rate for the calc
							END								
	SELECT @Divisor=CASE 
						WHEN RIGHT(@Period_Current,2)	IN ('06','12') THEN 6	-- We're using a range of 7 month FX rates so need to div by 6 for blended rate	
						ELSE 1		-- We're only using the current month rate so don't calculate an average rate
					END



	SELECT @GBP_Rate = SUM(ExchangeRate)/@Divisor FROM EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES WHERE ISOCode='GBP' AND JoinMonth BETWEEN @DateRangeStart AND @Period_Format
	SELECT @SGD_Rate = SUM(ExchangeRate)/@Divisor FROM EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES WHERE ISOCode='SGD' AND JoinMonth BETWEEN @DateRangeStart AND @Period_Format


	UPDATE 
		IBNR.dbo.IBNR_Quarterly_SunGL_Staging 
	SET
		GrossIBNRChange_Total_Rpt1=(1.00000 / @GBP_Rate) * GrossIBNRChange_Total,
		CededIBNRChange_Total_Rpt1=(1.00000 / @GBP_Rate) * CededIBNRChange_Total,
		GrossIBNRChange_Total_Rpt2=CASE WHEN L01='LSS' THEN (1.00000 / @SGD_Rate) * GrossIBNRChange_Total ELSE NULL END,
		CededIBNRChange_Total_Rpt2=CASE WHEN L01='LSS' THEN (1.00000 / @SGD_Rate) * CededIBNRChange_Total ELSE NULL END,
		Rpt1CurCode='GBP',
		Rpt2CurCode=CASE WHEN L01='LSS' THEN 'SGD' ELSE NULL END
	WHERE
		MBU='LYC'

-- END f Llloyds Reporting Currency Update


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


