-- Database: IBNR
-- Schema: dbo
-- Procedure: sp_IBNR_PreAllocation_Change_Calculation_RI

CREATE            PROC [dbo].sp_IBNR_PreAllocation_Change_Calculation_RI 
	@CURRENTQUARTER VARCHAR(7), -- Expects format of 'YYYY0MM' as input
	@LloydsFlag BIT,  -- Expects 0 for non lloyds and 1 for lloyds
	@PolicySource VARCHAR(25), -- Expects RI
	@TableOption VARCHAR(50), -- CAT, Non CAT
	@AdhocAllocationFlag SMALLINT=0
AS 
BEGIN
--------------------------------------------------------------------------------------------------
--DECLARE @CURRENTQUARTER VARCHAR(10) = '2023012';
--DECLARE @LloydsFlag bit = 1;
--DECLARE @PolicySource VARCHAR(25)='RI'
--DECLARE @TableOption VARCHAR(25)='NON CAT'
--DECLARE @AdhocAllocationFlag SMALLINT=0;
  --SM 12-21-2021  inlcuding the spl adjustments that has been added during non Actuarial qrters

  --#HOTFIX#
 
DECLARE @CURRENTQUARTER_SLASH   VARCHAR(10) =  FORMAT( CAST(LEFT(@CURRENTQUARTER,4) +'/' + RIGHT(@CURRENTQUARTER,2) +'/01' AS DATETIME) , 'yyyy/MM', 'en-US' );
DECLARE @CURRENTQUARTER_DATE   datetime =  CAST(LEFT(@CURRENTQUARTER,4) +'/' + RIGHT(@CURRENTQUARTER,2) +'/01' AS DATETIME); 

--IP2-727
DECLARE @ImpactAY INT    --Impacted AY is setting to 4 most recent four years there will no impact , beyond just the current TY/AY impact
SELECT @ImpactAY  = YEAR(@CURRENTQUARTER_DATE)  -4
 
---Including the spl adjustments went it in Q1 and Q3
DECLARE @lasqtr INT;
DECLARE @nonlasqtr INT;
		IF DATEPART(QUARTER, @CURRENTQUARTER_DATE) IN ( 2, 4 )
		BEGIN
			SELECT @lasqtr = -6;
			SELECT @nonlasqtr = -3;
		END;
		ELSE IF DATEPART(QUARTER, @CURRENTQUARTER_DATE) IN ( 1, 3 )-- When running this proc in Q1 and Q3  will take the diffrenc from last qrt inseted of 6 month 
		BEGIN
			SELECT @lasqtr = -3;
			SELECT @nonlasqtr = -1; --setting this -1  so that it will not pick up any thing for spl adjustment 
		END;

---Including the spl adjustments went it in Q1 and Q3
DECLARE @PRIORQUARTER   VARCHAR(10) =  FORMAT( DATEADD(MONTH,@lasqtr, CAST(LEFT(@CURRENTQUARTER,4) +'/' + RIGHT(@CURRENTQUARTER,2) +'/01' AS DATETIME)) , 'yyyy0MM', 'en-US' );
DECLARE @NonACCPRIORQUARTER   VARCHAR(10) =  FORMAT( DATEADD(MONTH,@nonlasqtr, CAST(LEFT(@CURRENTQUARTER,4) +'/' + RIGHT(@CURRENTQUARTER,2) +'/01' AS DATETIME)) , 'yyyy0MM', 'en-US' );
DECLARE @PRIORQUARTER_SLASH   VARCHAR(10) =  FORMAT( DATEADD(MONTH,@lasqtr, CAST(LEFT(@CURRENTQUARTER,4) +'/' + RIGHT(@CURRENTQUARTER,2) +'/01' AS DATETIME)) , 'yyyy/MM', 'en-US' );
DECLARE @NonACCPRIORQUARTER_SLASH    VARCHAR(10) = FORMAT( DATEADD(MONTH,@nonlasqtr, CAST(LEFT(@CURRENTQUARTER,4) +'/' + RIGHT(@CURRENTQUARTER,2) +'/01' AS DATETIME)) , 'yyyy/MM', 'en-US' );
--SELECT @PRIORQUARTER,@PRIORQUARTER_SLASH,@NonACCPRIORQUARTER,@NonACCPRIORQUARTER_SLASH 
	DECLARE @MonthIBNRDatePeriod VARCHAR(7);  -- This is the 'real' date to use for claim or earnings based calc
	SELECT @MonthIBNRDatePeriod =  MAX(SUNPERIOD) FROM ibnr.[dbo].[IBNR_WorkTable_Monthly_Final_RI]; -- The last month that we have run Monthly IBNR Process
	DECLARE @MonthIBNRDatePeriod_Date   DATETIME =  CAST(LEFT(@MonthIBNRDatePeriod,4) +'/' + RIGHT(@MonthIBNRDatePeriod,2) +'/01' AS DATETIME); 

	-- if we re-run an old quarter end use the latest month end for that quarter
	IF  @CURRENTQUARTER_DATE<   @MonthIBNRDatePeriod_Date
	  BEGIN
		SET @MonthIBNRDatePeriod=@CURRENTQUARTER;	
	  END;



	 SELECT * INTO  #QTD_IBNR_From_Earnings FROM (
	SELECT 	PolicySource,	Sun_T1_Code,	TransactionBranchCode,	TransactionInsurerCode,	ReportingOffice,	Sun_T2_Code,	ActuarialLOB,	YearOfAccount,	AssumedDirectFlag,	TransactionASLOB,	AccidentYear,	OnShoreFlag,	T9_PropCasualtyFlag,	WrittenPremUSD,	UeprUSD,	EarnPremUSD,	EarnCededPremUSD,	PaidLossUSD,	PaidExpUSD,	PaidLAEUSD,	PaidLossCededUSD,	PaidExpCededUSD,	PaidLAECededUSD,	ReserveUSD,	ReserveExpUSD,	ReserveCededUSD,	ReserveExpCededUSD,	NoClaimRebatePremCreditUSD,	LossPickPercentage,	ULAEPercentage,	IBNR_LossPercentage,	IBNR_AlaePercentage,	IBNR_GrossLossChange,	IBNR_GrossAlaeChange,	IBNR_CededLossChange,	IBNR_CededAlaeChange,	GrossIBNRChange,	CededIBNRChange,	Accrued_GrossIBNR,	Accrued_CededIBNR,	LossPickPercentageCeded,	TransactionICP,	Sol2Key,	LloydsFlag,	ContractNumber,	WrittenPremOrig,	UeprOrig,	EarnPremOrig,	EarnCededPremOrig,	PaidLossOrig,	PaidExpOrig,	PaidLAEOrig,	PaidLossCededOrig,	PaidExpCededOrig,	PaidLAECededOrig,	ReserveOrig,	ReserveExpOrig,	ReserveCededOrig,	ReserveExpCededOrig,	NoClaimRebatePremCreditOrig,	IBNR_GrossLossChangeOrig,	IBNR_GrossAlaeChangeOrig,	IBNR_CededLossChangeOrig,	IBNR_CededAlaeChangeOrig,	GrossIBNRChangeOrig,	CededIBNRChangeOrig,	Accrued_GrossIBNROrig,	Accrued_CededIBNROrig,	OrigCurCode,	MBU,	L01,	L02,	L03,	L04,	L05,	L06,	L07,	L08,	L09,	L10,	GD1,	RPTCURR1_CD,	RPTCURR2_CD,	CatCode
	FROM IBNR..IBNR_WorkTable_Monthly_Final_RI WHERE SunPeriod=@MonthIBNRDatePeriod-- AND ISNULL(CatCode,'')=''
	UNION ALL
SELECT *
FROM
(
    SELECT PolicySource,
           Sun_T1_Code,
           TransactionBranchCode,
           TransactionInsurerCode,
           ReportingOffice,
           Sun_T2_Code,
           ActuarialLOB,
           YearOfAccount,
           AssumedDirectFlag,
           TransactionASLOB,
           AccidentYear,
           OnShoreFlag,
           T9_PropCasualtyFlag,
           -WrittenPremUSD AS WrittenPremUSD,
           -UeprUSD AS UeprUSD,
           -EarnPremUSD AS EarnPremUSD,
           -EarnCededPremUSD AS EarnCededPremUSD,
           -PaidLossUSD AS PaidLossUSD,
           -PaidExpUSD AS PaidExpUSD,
           -PaidLAEUSD AS PaidLAEUSD,
           -PaidLossCededUSD AS PaidLossCededUSD,
           -PaidExpCededUSD AS PaidExpCededUSD,
           -PaidLAECededUSD AS PaidLAECededUSD,
           -ReserveUSD AS ReserveUSD,
           -ReserveExpUSD AS ReserveExpUSD,
           -ReserveCededUSD AS ReserveCededUSD,
           -ReserveExpCededUSD AS ReserveExpCededUSD,
           -NoClaimRebatePremCreditUSD AS NoClaimRebatePremCreditUSD,
           LossPickPercentage,
           ULAEPercentage,
           IBNR_LossPercentage,
           IBNR_AlaePercentage,
           -IBNR_GrossLossChange AS IBNR_GrossLossChange,
           -IBNR_GrossAlaeChange AS IBNR_GrossAlaeChange,
           -IBNR_CededLossChange AS IBNR_CededLossChange,
           -IBNR_CededAlaeChange AS IBNR_CededAlaeChange,
           -GrossIBNRChange AS GrossIBNRChange,
           -CededIBNRChange AS CededIBNRChange,
           -Accrued_GrossIBNR AS Accrued_GrossIBNR,
           -Accrued_CededIBNR AS Accrued_CededIBNR,
           LossPickPercentageCeded,
           TransactionICP,
           Sol2Key,
           LloydsFlag,
           ContractNumber,
           -WrittenPremOrig WrittenPremOrig,
           -UeprOrig UeprOrig,
           -EarnPremOrig EarnPremOrig,
           -EarnCededPremOrig EarnCededPremOrig,
           -PaidLossOrig PaidLossOrig,
           -PaidExpOrig PaidExpOrig,
           -PaidLAEOrig PaidLAEOrig,
           -PaidLossCededOrig PaidLossCededOrig,
           -PaidExpCededOrig PaidExpCededOrig,
           -PaidLAECededOrig PaidLAECededOrig,
           -ReserveOrig ReserveOrig,
           -ReserveExpOrig ReserveExpOrig,
           -ReserveCededOrig ReserveCededOrig,
           -ReserveExpCededOrig ReserveExpCededOrig,
           -NoClaimRebatePremCreditOrig NoClaimRebatePremCreditOrig,
           -IBNR_GrossLossChangeOrig IBNR_GrossLossChangeOrig,
           -IBNR_GrossAlaeChangeOrig IBNR_GrossAlaeChangeOrig,
           -IBNR_CededLossChangeOrig IBNR_CededLossChangeOrig,
           -IBNR_CededAlaeChangeOrig IBNR_CededAlaeChangeOrig,
           -GrossIBNRChangeOrig GrossIBNRChangeOrig,
           -CededIBNRChangeOrig CededIBNRChangeOrig,
           -Accrued_GrossIBNROrig Accrued_GrossIBNROrig,
           -Accrued_CededIBNROrig Accrued_CededIBNROrig,
           OrigCurCode,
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
           RPTCURR1_CD,
           RPTCURR2_CD,
           CatCode
    FROM IBNR..IBNR_WorkTable_Monthly_Final_RI
    WHERE SunPeriod = IIF(RIGHT(@PRIORQUARTER, 2) = '12', '9999999', @PRIORQUARTER) -- AND ISNULL(CatCode,'')=''
    EXCEPT
    SELECT M.PolicySource,
           Sun_T1_Code,
           TransactionBranchCode,
           TransactionInsurerCode,
           ReportingOffice,
           Sun_T2_Code,
           ActuarialLOB,
           M.YearOfAccount,
           AssumedDirectFlag,
           TransactionASLOB,
           AccidentYear,
           OnShoreFlag,
           T9_PropCasualtyFlag,
           -WrittenPremUSD AS WrittenPremUSD,
           -UeprUSD AS UeprUSD,
           -EarnPremUSD AS EarnPremUSD,
           -EarnCededPremUSD AS EarnCededPremUSD,
           -PaidLossUSD AS PaidLossUSD,
           -PaidExpUSD AS PaidExpUSD,
           -PaidLAEUSD AS PaidLAEUSD,
           -PaidLossCededUSD AS PaidLossCededUSD,
           -PaidExpCededUSD AS PaidExpCededUSD,
           -PaidLAECededUSD AS PaidLAECededUSD,
           -ReserveUSD AS ReserveUSD,
           -ReserveExpUSD AS ReserveExpUSD,
           -ReserveCededUSD AS ReserveCededUSD,
           -ReserveExpCededUSD AS ReserveExpCededUSD,
           -NoClaimRebatePremCreditUSD AS NoClaimRebatePremCreditUSD,
           LossPickPercentage,
           ULAEPercentage,
           IBNR_LossPercentage,
           IBNR_AlaePercentage,
           -IBNR_GrossLossChange AS IBNR_GrossLossChange,
           -IBNR_GrossAlaeChange AS IBNR_GrossAlaeChange,
           -IBNR_CededLossChange AS IBNR_CededLossChange,
           -IBNR_CededAlaeChange AS IBNR_CededAlaeChange,
           -GrossIBNRChange AS GrossIBNRChange,
           -CededIBNRChange AS CededIBNRChange,
           -Accrued_GrossIBNR AS Accrued_GrossIBNR,
           -Accrued_CededIBNR AS Accrued_CededIBNR,
           LossPickPercentageCeded,
           TransactionICP,
           Sol2Key,
           LloydsFlag,
           ContractNumber,
           -WrittenPremOrig WrittenPremOrig,
           -UeprOrig UeprOrig,
           -EarnPremOrig EarnPremOrig,
           -EarnCededPremOrig EarnCededPremOrig,
           -PaidLossOrig PaidLossOrig,
           -PaidExpOrig PaidExpOrig,
           -PaidLAEOrig PaidLAEOrig,
           -PaidLossCededOrig PaidLossCededOrig,
           -PaidExpCededOrig PaidExpCededOrig,
           -PaidLAECededOrig PaidLAECededOrig,
           -ReserveOrig ReserveOrig,
           -ReserveExpOrig ReserveExpOrig,
           -ReserveCededOrig ReserveCededOrig,
           -ReserveExpCededOrig ReserveExpCededOrig,
           -NoClaimRebatePremCreditOrig NoClaimRebatePremCreditOrig,
           -IBNR_GrossLossChangeOrig IBNR_GrossLossChangeOrig,
           -IBNR_GrossAlaeChangeOrig IBNR_GrossAlaeChangeOrig,
           -IBNR_CededLossChangeOrig IBNR_CededLossChangeOrig,
           -IBNR_CededAlaeChangeOrig IBNR_CededAlaeChangeOrig,
           -GrossIBNRChangeOrig GrossIBNRChangeOrig,
           -CededIBNRChangeOrig CededIBNRChangeOrig,
           -Accrued_GrossIBNROrig Accrued_GrossIBNROrig,
           -Accrued_CededIBNROrig Accrued_CededIBNROrig,
           OrigCurCode,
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
           RPTCURR1_CD,
           RPTCURR2_CD,
           CatCode
    FROM IBNR..IBNR_WorkTable_Monthly_Final_RI M
        INNER JOIN
        (
					   SELECT *
			FROM IBNR.dbo.stg_ADJ_RI_Non_Cat
			WHERE ADJPeriod = @NonACCPRIORQUARTER_SLASH AND  ISNULL(ADHOC_L04,'')= '' and ISNULL(ADHOC_L10,'')= ''
				  AND GrossUltimate <> 0 
			UNION
			SELECT *
			FROM IBNR.dbo.stg_ADJ_RI_Non_Cat_Lloyds
			WHERE ADJPeriod = @NonACCPRIORQUARTER_SLASH AND  ISNULL(ADHOC_L04,'')= '' and ISNULL(ADHOC_L10,'')= ''
				  AND GrossUltimate <> 0
        ) A
            ON A.YearOfAccount = M.YearOfAccount
               AND ActuarialLOB = A.ReserveGroup
    WHERE SunPeriod = IIF(RIGHT(@PRIORQUARTER, 2) = '12', '9999999', @PRIORQUARTER) -- AND ISNULL(CatCode,'')=''
) x
--	WHERE   ActuarialLOB ='Bermuda RI - A&H/Specialty (PA/Life/WC Cat Only)' AND YearOfAccount ='2021'
UNION
SELECT M.PolicySource,
       Sun_T1_Code,
       TransactionBranchCode,
       TransactionInsurerCode,
       ReportingOffice,
       Sun_T2_Code,
       ActuarialLOB,
       M.YearOfAccount,
       AssumedDirectFlag,
       TransactionASLOB,
       AccidentYear,
       OnShoreFlag,
       T9_PropCasualtyFlag,
       -WrittenPremUSD AS WrittenPremUSD,
       -UeprUSD AS UeprUSD,
       -EarnPremUSD AS EarnPremUSD,
       -EarnCededPremUSD AS EarnCededPremUSD,
       -PaidLossUSD AS PaidLossUSD,
       -PaidExpUSD AS PaidExpUSD,
       -PaidLAEUSD AS PaidLAEUSD,
       -PaidLossCededUSD AS PaidLossCededUSD,
       -PaidExpCededUSD AS PaidExpCededUSD,
       -PaidLAECededUSD AS PaidLAECededUSD,
       -ReserveUSD AS ReserveUSD,
       -ReserveExpUSD AS ReserveExpUSD,
       -ReserveCededUSD AS ReserveCededUSD,
       -ReserveExpCededUSD AS ReserveExpCededUSD,
       -NoClaimRebatePremCreditUSD AS NoClaimRebatePremCreditUSD,
       LossPickPercentage,
       ULAEPercentage,
       IBNR_LossPercentage,
       IBNR_AlaePercentage,
       -IBNR_GrossLossChange AS IBNR_GrossLossChange,
       -IBNR_GrossAlaeChange AS IBNR_GrossAlaeChange,
       -IBNR_CededLossChange AS IBNR_CededLossChange,
       -IBNR_CededAlaeChange AS IBNR_CededAlaeChange,
       -GrossIBNRChange AS GrossIBNRChange,
       -CededIBNRChange AS CededIBNRChange,
       -Accrued_GrossIBNR AS Accrued_GrossIBNR,
       -Accrued_CededIBNR AS Accrued_CededIBNR,
       LossPickPercentageCeded,
       TransactionICP,
       Sol2Key,
       LloydsFlag,
       ContractNumber,
       -WrittenPremOrig WrittenPremOrig,
       -UeprOrig UeprOrig,
       -EarnPremOrig EarnPremOrig,
       -EarnCededPremOrig EarnCededPremOrig,
       -PaidLossOrig PaidLossOrig,
       -PaidExpOrig PaidExpOrig,
       -PaidLAEOrig PaidLAEOrig,
       -PaidLossCededOrig PaidLossCededOrig,
       -PaidExpCededOrig PaidExpCededOrig,
       -PaidLAECededOrig PaidLAECededOrig,
       -ReserveOrig ReserveOrig,
       -ReserveExpOrig ReserveExpOrig,
       -ReserveCededOrig ReserveCededOrig,
       -ReserveExpCededOrig ReserveExpCededOrig,
       -NoClaimRebatePremCreditOrig NoClaimRebatePremCreditOrig,
       -IBNR_GrossLossChangeOrig IBNR_GrossLossChangeOrig,
       -IBNR_GrossAlaeChangeOrig IBNR_GrossAlaeChangeOrig,
       -IBNR_CededLossChangeOrig IBNR_CededLossChangeOrig,
       -IBNR_CededAlaeChangeOrig IBNR_CededAlaeChangeOrig,
       -GrossIBNRChangeOrig GrossIBNRChangeOrig,
       -CededIBNRChangeOrig CededIBNRChangeOrig,
       -Accrued_GrossIBNROrig Accrued_GrossIBNROrig,
       -Accrued_CededIBNROrig Accrued_CededIBNROrig,
       OrigCurCode,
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
       RPTCURR1_CD,
       RPTCURR2_CD,
       CatCode
FROM IBNR..IBNR_WorkTable_Monthly_Final_RI M
    INNER JOIN
    (
			   SELECT *
		FROM IBNR.dbo.stg_ADJ_RI_Non_Cat
		WHERE ADJPeriod = @NonACCPRIORQUARTER_SLASH AND  ISNULL(ADHOC_L04,'')= '' and ISNULL(ADHOC_L10,'')= ''
			  AND GrossUltimate <> 0
		UNION
		SELECT *
		FROM IBNR.dbo.stg_ADJ_RI_Non_Cat_Lloyds
		WHERE ADJPeriod = @NonACCPRIORQUARTER_SLASH AND  ISNULL(ADHOC_L04,'')= '' and ISNULL(ADHOC_L10,'')= ''
			  AND GrossUltimate <> 0
    ) A
        ON A.YearOfAccount = M.YearOfAccount
           AND ActuarialLOB = A.ReserveGroup
WHERE SunPeriod = IIF(RIGHT(@NonACcPRIORQUARTER, 2) = '12', '9999999', @NonACcPRIORQUARTER)  -- AND ISNULL(CatCode,'')=''

) X;

	 SELECT a.actuariallob, a.YearofAccount,l04,a.catcode, a.AccidentYear,InsurerCode,BranchCode, a.Lloydsflag,  SUM(EarningUSD) EarningUSD, SUM(a.[Gross Paid Losses]) Paid, SUM(a.OSLR) OSLR  
	 , SUM(a.[Gross Paid Losses CAT]) Paid_CAT, SUM(a.[OSLR CAT]) OSLR_CAT  
	 INTO #ITD_Earning 
	 FROM (
		 SELECT 
		 actuariallob
		 ,IIF (RPT_OFC_NM IN ('Miami Lloyds Coverholder','Lloyds','Lloyds China') OR [source]='Openbox' ,1,0) AS Lloydsflag
		 , UNDERWRITING_YEAR AS YearofAccount
		 --, UNDERWRITING_YEAR AS AccidentYear
		 ,CAST(YEAR(ISNULL(U.topside_reg_date,U.reg_date) ) AS CHAR(4)) AS AccidentYear
		 , InsurerCode
		 , T7_CODE AS BranchCode
		 , '' catcode
		 ,L04
		 , ISNULL(SUMMABLE_WRTN_PREM_ALL_DOC_TYPES_USD,0)- ISNULL(SUMMABLE_UEPR_USD,0)- ISNULL(SUMMABLE_WRTN_PREM_Reinstatement_Premium_USD,0) - ISNULL(SUMMABLE_NO_CLM_RBT_USD,0) AS EarningUSD
		 , 0 AS [Gross Paid Losses]
		 , 0 AS [OSLR]
		 , 0 AS [Gross Paid Losses CAT]
		 , 0 AS [OSLR CAT]
		  FROM EDW_PREPROD..RS_TIRS_UNDERWRITING U
		  WHERE reg_date <=@CURRENTQUARTER_DATE
		UNION ALL
		SELECT 
		actuariallob
		,IIF (RPT_OFC_NM IN ('Miami Lloyds Coverholder','Lloyds','Lloyds China') OR [source]='Openbox' ,1,0) AS Lloydsflag
		, UNDERWRITING_YEAR
		, AccidentYear
		, InsurerCode
		 , T7_CODE
		, C.CatCode
		, C.L04
		, 0--  - SUMMABLE_NO_CLM_RBT_USD  
		, IIF(C.CatCode='', ISNULL(SUMMABLE_LOSS_PAID_USD,0) +ISNULL(SUMMABLE_LAE_USD,0) + ISNULL(SUMMABLE_CASH_LOSS_ADV_AMT_USD,0) - ISNULL(SUMMABLE_CASH_LOSS_REFUND_USD,0),0)	[Gross Paid Losses]
		, IIF(C.CatCode='',ISNULL(C.SUMMABLE_OS_LOSS_USD,0) +ISNULL(C.SUMMABLE_OS_LOSS_EXP_USD,0),0) [OSLR]
		, IIF(C.CatCode<>'', ISNULL(SUMMABLE_LOSS_PAID_USD,0) +ISNULL(SUMMABLE_LAE_USD,0) + ISNULL(SUMMABLE_CASH_LOSS_ADV_AMT_USD,0) - ISNULL(SUMMABLE_CASH_LOSS_REFUND_USD,0),0)	[Gross Paid Losses CAT]
		, IIF(C.CatCode<>'',ISNULL(C.SUMMABLE_OS_LOSS_USD,0) +ISNULL(C.SUMMABLE_OS_LOSS_EXP_USD,0),0) [OSLR CAT]

		FROM EDW_PREPROD..RS_TIRS_CLAIMS C
		WHERE-- SUMMABLE_NO_CLM_RBT_USD <> 0 AND 
		 reg_date <=@CURRENTQUARTER_DATE
		)a
		GROUP BY actuariallob,YearofAccount,l04,a.catcode, a.AccidentYear, a.Lloydsflag,InsurerCode,BranchCode;

	IF  @AdhocAllocationFlag=0
	BEGIN

 
		;WITH ITD_IBNR_PRIOR_QUARTER AS 
		(	
			SELECT 
				ActuarialLob,
					LloydsFlag,
					YearOfAccount,
					AccidentYear,
					--SUM(GrossUltimate) AS Ultimate,
					SUM(GrossIBNR) AS GrossIBNR
			 FROM (
				SELECT * FROM (
SELECT *
FROM
(
    SELECT ActuarialLob,
           LloydsFlag,
           YearOfAccount,
           AccidentYear,
           --GrossUltimate,
           GrossIBNR
    FROM IBNR.dbo.Adjustments_Qtr_RI
    WHERE SUNPeriod = @PRIORQUARTER
          AND ISNULL(LloydsFlag, 0) = @LloydsFlag
    EXCEPT
    SELECT ActuarialLob,
           LloydsFlag,
           R.YearOfAccount,
           AccidentYear,
           --GrossUltimate,
           GrossIBNR
    FROM IBNR.dbo.Adjustments_Qtr_RI R
        INNER JOIN
        (
			SELECT *
			FROM IBNR.dbo.stg_ADJ_RI_Non_Cat
			WHERE ADJPeriod = @NonACcPRIORQUARTER_SLASH AND  ISNULL(ADHOC_L04,'')= '' and ISNULL(ADHOC_L10,'')= ''
			AND GrossUltimate <> 0
			UNION
			SELECT *
			FROM IBNR.dbo.stg_ADJ_RI_Non_Cat_Lloyds
			WHERE ADJPeriod = @NonACcPRIORQUARTER_SLASH AND  ISNULL(ADHOC_L04,'')= '' and ISNULL(ADHOC_L10,'')= ''
			AND GrossUltimate <> 0

        ) A
            ON A.YearOfAccount = R.YearOfAccount
               AND A.ReserveGroup = R.ActuarialLob
               AND ISNULL(A.ADHOC_L04,'') = ISNULL(R.ADHOC_L04,'')
    WHERE SUNPeriod = @PRIORQUARTER
      AND ISNULL(A.ADHOC_L04,'') = ISNULL(R.ADHOC_L04,'')
) X

UNION 

           SELECT ActuarialLob,
           LloydsFlag,
           R.YearOfAccount,
           AccidentYear,
           --GrossUltimate,
           GrossIBNR
    FROM IBNR.dbo.Adjustments_Qtr_RI R
        INNER JOIN
		 (SELECT *
		FROM IBNR.dbo.stg_ADJ_RI_Non_Cat
		WHERE ADJPeriod = @NonACcPRIORQUARTER_SLASH
			  AND GrossUltimate <> 0 AND  ISNULL(ADHOC_L04,'')= '' and ISNULL(ADHOC_L10,'')= ''
		UNION
		SELECT *
		FROM IBNR.dbo.stg_ADJ_RI_Non_Cat_Lloyds
		WHERE ADJPeriod = @NonACcPRIORQUARTER_SLASH
			  AND GrossUltimate <> 0 AND  ISNULL(ADHOC_L04,'')= '' and ISNULL(ADHOC_L10,'')= ''

        ) A
            ON A.YearOfAccount = R.YearOfAccount
               AND A.ReserveGroup = R.ActuarialLob
              AND ISNULL(A.ADHOC_L04,'') = ISNULL(R.ADHOC_L04,'')
    WHERE SUNPeriod = @NonACcPRIORQUARTER  
          AND ISNULL(LloydsFlag, 0) = @LloydsFlag
) 
X
			)a
			GROUP BY ActuarialLOB,LloydsFlag,YearofAccount,accidentyear
		)
		  , QTD_IBNR_EARN AS ( 
				SELECT ActuarialLOB,LloydsFlag, YearofAccount,accidentyear
				, SUM(IIF(ISNULL(CatCode,'')='',Accrued_GrossIBNR,0)) AS Ultimate
				, SUM(IIF(ISNULL(CatCode,'')<>'',Accrued_GrossIBNR,0)) AS Ultimate_CAT
				, SUM( IIF(ISNULL(CatCode,'')='',GrossIBNRChange,0)) AS GrossIBNRChange--, SUM(Q.PaidLossUSD)PaidLossUSD			
				, SUM( IIF(ISNULL(CatCode,'')<>'',GrossIBNRChange,0)) AS GrossIBNRChange_CAT--, SUM(Q.PaidLossUSD)PaidLossUSD
				 FROM #QTD_IBNR_From_Earnings Q
				 WHERE ISNULL(q.LloydsFlag,0)=@LloydsFlag
				GROUP BY ActuarialLOB,LloydsFlag,YearofAccount,accidentyear
		)
	 


	,ITD_IBNR_NOT_Current_AY_with_QuarterChange AS (
		SELECT ActuarialLob, YearOfAccount, SUM(a.GrossIBNR) AS GROSSIBNR FROM (
			SELECT Q.ActuarialLob, Q.YearOfAccount, Q.GrossIBNR  FROM ITD_IBNR_PRIOR_QUARTER Q WHERE Q.AccidentYear <> YEAR(@CURRENTQUARTER_DATE) AND ISNULL(Q.LloydsFlag,0)=@LloydsFlag
			UNION ALL 
			SELECT  Q.ActuarialLob, Q.YearOfAccount, Q.GrossIBNRChange FROM QTD_IBNR_EARN Q  WHERE q.accidentyear <> YEAR(@CURRENTQUARTER_DATE) AND ISNULL(Q.LloydsFlag,0)=@LloydsFlag
			UNION ALL 
			SELECT ReserveGroup, YearOfAccount,GrossUltimate FROM ibnr.dbo.stg_ADJ_RI_Non_Cat WHERE ISNULL(AdhocAllocationFlag,0)=@AdhocAllocationFlag AND ADJPeriod=@currentquarter_slash AND YearOfAccount <> YEAR(@CURRENTQUARTER_DATE) AND GrossUltimate <> 0 AND @LloydsFlag=0 AND  ISNULL(ADHOC_L04,'')= '' and ISNULL(ADHOC_L10,'')= ''
			UNION ALL 
			SELECT ReserveGroup, YearOfAccount,GrossUltimate FROM ibnr.dbo.stg_ADJ_RI_Non_Cat_Lloyds  WHERE ISNULL(AdhocAllocationFlag,0)=@AdhocAllocationFlag AND ADJPeriod=@currentquarter_slash AND YearOfAccount <> YEAR(@CURRENTQUARTER_DATE)  AND GrossUltimate <> 0 AND @LloydsFlag=1 AND  ISNULL(ADHOC_L04,'')= '' and ISNULL(ADHOC_L10,'')= ''
		)a
		  GROUP BY ActuarialLob, YearOfAccount
	) 
	
	,Earning_NOT_Current_AY AS (
			SELECT actuariallob, YearofAccount, SUM(EarningUSD)EarningUSD 
			FROM #ITD_Earning 
			WHERE AccidentYear <> YEAR(@CURRENTQUARTER_DATE)
			AND ISNULL(Lloydsflag,0)=@LloydsFlag
			GROUP BY actuariallob,YearofAccount
			HAVING SUM(EarningUSD) <> 0
	)

	,ratios AS (
		SELECT  
		ISNULL(I.ActuarialLob,E.actuariallob) AS ActuarialLob,
		ISNULL(I.YearOfAccount,E.YearOfAccount) AS YearOfAccount,
		 I.GROSSIBNR/E.EarningUSD AS ratio  FROM Earning_NOT_Current_AY E FULL OUTER JOIN ITD_IBNR_NOT_Current_AY_with_QuarterChange I ON E.actuariallob COLLATE DATABASE_DEFAULT=I.ActuarialLob COLLATE DATABASE_DEFAULT
		AND E.yearofaccount=I.YearOfAccount
	)

	,non_CAT_EARNING_ITD AS 
	(
	SELECT ActuarialLob,YearOfAccount,Accidentyear,lloydsflag
	, SUM(EarningUSD)  EarningUSD
	,SUM(E.paid) paid
	,SUM(E.OSLR)  OSLR
	FROM 
	#ITD_Earning E
	WHERE ISNULL(E.Lloydsflag,0) = E.Lloydsflag
	GROUP BY  ActuarialLob,YearOfAccount,Accidentyear,lloydsflag

	)
	
	--, [changes] AS (
		SELECT a.actuariallob,a.yearofaccount,a.accidentyear, a.lloydsflag
		,SUM(a.IBNR_ITD) AS IBNR_ITD
		,SUM(IBNR_PRIOR_QTR) AS IBNR_PRIOR_QTR
		,SUM(NonActuarialChange) AS NonActuarialChange
		,SUM(NonActuarialChange_CAT) AS NonActuarialChange_CAT
		,SUM(ISNULL(IBNR_ITD,0)-ISNULL(IBNR_PRIOR_QTR,0)-ISNULL(NonActuarialChange,0)) AS ActuarialChange
		,SUM(EarningUSD) EarningUSD 
		,SUM(PAID) paid
		,SUM(OSLR) oslr
		INTO #changes
		 FROM (
			SELECT 
			COALESCE(E.actuariallob,I.ActuarialLob,Q.actuariallob COLLATE DATABASE_DEFAULT) AS actuariallob
			,COALESCE(E.yearofaccount, I.YearOfAccount,Q.yearofaccount ) AS yearofaccount
			,COALESCE(E.accidentyear, I.AccidentYear,Q.AccidentYear COLLATE DATABASE_DEFAULT) AS accidentyear
			,COALESCE(E.lloydsflag,I.LloydsFlag,Q.lloydsflag) LloydsFlag
			,E.EarningUSD
			,E.EarningUSD * R.ratio AS IBNR_ITD
			,I.GrossIBNR AS IBNR_PRIOR_QTR
			,Q.GrossIBNRChange  AS  NonActuarialChange -- QTD_CHANGE
			,Q.GrossIBNRChange_CAT AS  NonActuarialChange_CAT --QTD_CHANGE_CAT
			--,(E.EarningUSD * R.ratio) - i.GrossIBNR - Q.GrossIBNRChange AS Change
			,E.paid
			,E.OSLR
			FROM non_CAT_EARNING_ITD E
				FULL outer JOIN ITD_IBNR_PRIOR_QUARTER I ON
				I.ActuarialLob   COLLATE DATABASE_DEFAULT=E.actuariallob  COLLATE DATABASE_DEFAULT 
			 AND I.YearOfAccount COLLATE DATABASE_default=E.YearofAccount
			 AND I.AccidentYear  COLLATE DATABASE_DEFAULT=E.AccidentYear COLLATE DATABASE_DEFAULT
			LEFT JOIN ratios R ON E.actuariallob=R.ActuarialLob COLLATE DATABASE_DEFAULT AND E.YearofAccount=R.YearOfAccount
			FULL outer JOIN QTD_IBNR_EARN Q ON 
			  Q.actuariallob COLLATE DATABASE_DEFAULT=COALESCE( E.actuariallob, I.ActuarialLob COLLATE DATABASE_DEFAULT ) 
			  AND Q.yearofaccount= COALESCE( E.yearofaccount, I.YearOfAccount COLLATE DATABASE_DEFAULT )
			  AND Q.accidentyear=COALESCE( E.accidentyear, I.AccidentYear COLLATE DATABASE_DEFAULT) 
			WHERE  		  COALESCE( E.yearofaccount, I.YearOfAccount ,Q.yearofaccount) < @ImpactAY   AND    COALESCE( E.accidentyear, I.AccidentYear, Q.accidentyear COLLATE DATABASE_DEFAULT)  <>YEAR(@CURRENTQUARTER_DATE)  
			UNION all
			SELECT 
			COALESCE(E.actuariallob ,I.ActuarialLob,Q.actuariallob COLLATE DATABASE_DEFAULT) AS actuariallob
			,COALESCE(E.yearofaccount, I.YearOfAccount,Q.yearofaccount ) AS yearofaccount
			,COALESCE(E.accidentyear, I.AccidentYear,Q.AccidentYear COLLATE DATABASE_DEFAULT) AS accidentyear
			,COALESCE(E.lloydsflag,I.LloydsFlag,Q.lloydsflag) LloydsFlag
			,E.EarningUSD
			,ISNULL(I.GrossIBNR,0) + ISNULL(Q.GrossIBNRChange,0) AS IBNR_ITD
			,I.GrossIBNR AS IBNR_PRIOR_QTR
			,Q.GrossIBNRChange
			,0 AS CAT_CHANGE
			,E.Paid
			,E.OSLR
			FROM non_CAT_EARNING_ITD E
				FULL outer JOIN ITD_IBNR_PRIOR_QUARTER I ON
				I.ActuarialLob   COLLATE DATABASE_DEFAULT=E.actuariallob  COLLATE DATABASE_DEFAULT 
			 AND I.YearOfAccount COLLATE DATABASE_default=E.YearofAccount
			 AND I.AccidentYear  COLLATE DATABASE_DEFAULT=E.AccidentYear COLLATE DATABASE_DEFAULT
			FULL outer JOIN QTD_IBNR_EARN Q ON Q.actuariallob COLLATE DATABASE_DEFAULT= COALESCE (E.actuariallob,I.ActuarialLob COLLATE DATABASE_DEFAULT)
			 AND Q.yearofaccount= COALESCE (E.yearofaccount,I.yearofaccount COLLATE DATABASE_DEFAULT)
			  AND Q.accidentyear=COALESCE (E.accidentyear,I.accidentyear COLLATE DATABASE_DEFAULT) 
			where 
			----IP2-727
			      COALESCE( E.yearofaccount, I.YearOfAccount ,Q.yearofaccount) >= @ImpactAY   or   COALESCE( E.accidentyear, I.AccidentYear, Q.accidentyear COLLATE DATABASE_DEFAULT)  =YEAR(@CURRENTQUARTER_DATE)     
			UNION ALL
			SELECT ReserveGroup, YearOfAccount,YearOfAccount AS accidentyear,'0',0, GrossUltimate,0,0,0,0,0 FROM ibnr.dbo.stg_ADJ_RI_Non_Cat WHERE ISNULL(AdhocAllocationFlag,0)=0 AND ADJPeriod=@currentquarter_slash AND YearOfAccount  >=  @ImpactAY     AND GrossUltimate <> 0 AND  ISNULL(ADHOC_L04,'')= '' and ISNULL(ADHOC_L10,'')= ''
			UNION ALL 
			SELECT ReserveGroup, YearOfAccount,YearOfAccount AS accidentyear,'1',0, GrossUltimate,0,0,0,0,0 FROM ibnr.dbo.stg_ADJ_RI_Non_Cat_Lloyds  WHERE ISNULL(AdhocAllocationFlag,0)=0 AND ADJPeriod=@currentquarter_slash AND YearOfAccount  >=  @ImpactAY     AND GrossUltimate <> 0 AND  ISNULL(ADHOC_L04,'')= '' and ISNULL(ADHOC_L10,'')= '' 

			) a
			GROUP BY  a.actuariallob,a.yearofaccount,a.accidentyear,a.LloydsFlag;
	--)

	IF @TableOption='Non Cat' AND @PolicySource in ('RI') 
		BEGIN 

		INSERT INTO IBNR.dbo.Adjustments_Qtr_RI_Deleted
			 (
				[SubmitDate]
				   ,[ITDPeriod]
				   ,[SUNPeriod]
				   ,[YearOfAccount]
				   ,[AccidentYear]
				   ,[LloydsFlag]
				   ,[ActuarialLob]
				   ,[GrossUltimate]
				   ,[ClaimPaidUSD]
				   ,[CededClaimPaidUSD]
				   ,[ClaimReserveUSD]
				   ,[CededClaimReserveUSD]
				   ,[GrossIBNR]
				   ,[CededIBNR]
				   ,[CededUltimate]
				   ,[AdhocAllocationFlag]
				   ,[EarningUSD]
				   ,[GrossIBNR_PriorQuarter]
				   ,[NonActuarialChange]
				   ,[NonActuarialChange_CAT]
				   ,[QuarterlyChange]
			)
			SELECT
				[SubmitDate]
				   ,[ITDPeriod]
				   ,[SUNPeriod]
				   ,[YearOfAccount]
				   ,[AccidentYear]
				   ,[LloydsFlag]
				   ,[ActuarialLob]
				   ,[GrossUltimate]
				   ,[ClaimPaidUSD]
				   ,[CededClaimPaidUSD]
				   ,[ClaimReserveUSD]
				   ,[CededClaimReserveUSD]
				   ,[GrossIBNR]
				   ,[CededIBNR]
				   ,[CededUltimate]
				   ,[AdhocAllocationFlag]
				   ,[EarningUSD]
				   ,[GrossIBNR_PriorQuarter]
				   ,[NonActuarialChange]
				   ,[NonActuarialChange_CAT]
				   ,[QuarterlyChange]
			 FROM 
				IBNR.dbo.Adjustments_Qtr_RI 
			 WHERE
				Sunperiod=@CURRENTQUARTER and LloydsFlag=@LloydsFlag;

		
		DELETE FROM ibnr.[dbo].[Adjustments_Qtr_RI] WHERE SUNPeriod=@CURRENTQUARTER AND  ISNULL(AdhocAllocationFlag,0)=0 AND LloydsFlag=@LloydsFlag;
		
		INSERT INTO ibnr.[dbo].[Adjustments_Qtr_RI]
				   ([SubmitDate]
				   ,[ITDPeriod]
				   ,[SUNPeriod]
				   ,[YearOfAccount]
				   ,[AccidentYear]
				   ,[LloydsFlag]
				   ,[ActuarialLob]
				   ,[GrossUltimate]
				   ,[ClaimPaidUSD]
				   ,[CededClaimPaidUSD]
				   ,[ClaimReserveUSD]
				   ,[CededClaimReserveUSD]
				   ,[GrossIBNR]
				   ,[CededIBNR]
				   ,[CededUltimate]
				   ,[AdhocAllocationFlag]
				   ,[EarningUSD]
				   ,[GrossIBNR_PriorQuarter]
				   ,[NonActuarialChange]
				   ,[NonActuarialChange_CAT]
				   ,[QuarterlyChange]
				   )
	
			SELECT 
			 GETDATE() AS SubmitDate	
			,@CURRENTQUARTER ITDPeriod	
			,@CURRENTQUARTER SUNPeriod	
			,YearOfAccount	
			,AccidentYear	
			,LloydsFlag	
			,ActuarialLob	
			,SUM(ISNULL(IBNR_ITD,0) + ISNULL(PAID,0) + ISNULL(oslr,0)) AS GrossUltimate	
			,SUM(paid) AS ClaimPaidUSD	
			,0 AS CededClaimPaidUSD	
			,SUM(oslr) AS ClaimReserveUSD	
			,0 CededClaimReserveUSD	
			,SUM(IBNR_ITD) GrossIBNR	
			,0 AS CededIBNR	
			,0 AS CededUltimate	
			,0 AS AdhocAllocationFlag
			,SUM(EarningUSD)EarningUSD
			,SUM(IBNR_PRIOR_QTR) AS GrossIBNR_PriorQuarter
			,SUM(NonActuarialChange) NonActuarialChange
			,SUM(NonActuarialChange_CAT) AS NonActuarialChange_CAT 
			,SUM(ActuarialChange) ActuarialChange 
			 FROM #changes 
			WHERE 1=1 AND LloydsFlag=@LloydsFlag
			GROUP BY actuariallob, YearofAccount,accidentyear,LloydsFlag
			ORDER BY actuariallob, YearofAccount,LloydsFlag;

			DROP TABLE #changes;
		END;

	IF @TableOption='Cat' AND @PolicySource in ('RI') 
		BEGIN
			INSERT INTO [dbo].[Adjustments_Qtr_RI_CAT_DELETED]
				   (		SubmitDate ,
							  ITDPeriod ,
							  SUNPeriod ,
							  YearOfAccount ,
							  AccidentYear ,
							  ActuarialLob ,
							  GrossUltimate ,
							  Insurer ,
							  Branch ,
							  LloydsFlag ,
							  CATCODE ,
							  ClaimPaidUSD ,
							  CededClaimPaidUSD ,
							  ClaimReserveUSD ,
							  CededClaimReserveUSD ,
							  GrossIBNR ,
							  CededIBNR ,
							  CededUltimate ,
							  AdhocAllocationFlag ,
							  GrossIBNR_PriorQuarter ,
							  NonActuarialChange_CAT,
							  QuarterlyChange )
 
						SELECT
							SubmitDate ,
							  ITDPeriod ,
							  SUNPeriod ,
							  YearOfAccount ,
							  AccidentYear ,
							  ActuarialLob ,
							  GrossUltimate ,
							  Insurer ,
							  Branch ,
							  LloydsFlag ,
							  CATCODE ,
							  ClaimPaidUSD ,
							  CededClaimPaidUSD ,
							  ClaimReserveUSD ,
							  CededClaimReserveUSD ,
							  GrossIBNR ,
							  CededIBNR ,
							  CededUltimate ,
							  AdhocAllocationFlag ,
							  GrossIBNR_PriorQuarter ,
							  NonActuarialChange_CAT,
							  QuarterlyChange 
			  FROM 
					IBNR.[dbo].[Adjustments_Qtr_RI_CAT]
			  WHERE 
				Sunperiod=@CURRENTQUARTER and ISNULL(LloydsFlag,0)=@LloydsFlag ;


				;WITH stg AS (
					SELECT ADJPeriod,	Insurer,	Branch,	CatCode,	PolicySource,	YearofAccount,	AccidentYear,	ReserveGroup,	GrossUltimate,AdhocAllocationFlag, 0 AS lloydsflag FROM IBNR..stg_ADJ_RI_Cat WHERE ADJPeriod=@CURRENTQUARTER_SLASH /* '2015/06'*/ AND @LloydsFlag=0 AND  ISNULL(AdhocAllocationFlag,0)=0 and ISNULL(ADHOC_L10,'')= '' 
					UNION ALL
					SELECT ADJPeriod,	Insurer,	Branch,	CatCode,	PolicySource,	YearofAccount,	AccidentYear,	ReserveGroup,	GrossUltimate,AdhocAllocationFlag,1 AS lloydsflag FROM IBNR..stg_ADJ_RI_Cat_Lloyds  WHERE ADJPeriod=@CURRENTQUARTER_SLASH /* '2015/06'*/  AND @LloydsFlag=1 AND  ISNULL(AdhocAllocationFlag,0)=0 and ISNULL(ADHOC_L10,'')= '' 
					)

					,QTD AS (

					 SELECT 
					 ActuarialLOB, TransactionInsurerCode,LloydsFlag, CatCode,l01, L04,l06, TransactionBranchCode,CAST(YearOfAccount AS CHAR(4)) AS YearOfAccount, AccidentYear
					 , SUM(GrossIBNRChange) AS GrossIBNRChange
					  FROM   #QTD_IBNR_From_Earnings
					 WHERE CatCode <>'' and ISNULL(LloydsFlag,0)=@LloydsFlag 
					 GROUP BY  ActuarialLOB, TransactionInsurerCode, CatCode,l01, L04,l06, TransactionBranchCode,YearOfAccount, AccidentYear,LloydsFlag

					)
					SELECT 
					  COALESCE(E.actuariallob  COLLATE DATABASE_DEFAULT,S.ReserveGroup  COLLATE DATABASE_DEFAULT,PQ.ActuarialLob  COLLATE DATABASE_DEFAULT, Q.ActuarialLOB COLLATE DATABASE_DEFAULT )   actuariallob
					, COALESCE(E.YearofAccount COLLATE DATABASE_DEFAULT,S.YearofAccount COLLATE DATABASE_DEFAULT, PQ.YearOfAccount COLLATE DATABASE_DEFAULT, Q.YearOfAccount COLLATE DATABASE_DEFAULT)  YearofAccount
					, COALESCE(E.AccidentYear COLLATE DATABASE_DEFAULT,S.AccidentYear COLLATE DATABASE_DEFAULT, PQ.AccidentYear  COLLATE DATABASE_DEFAULT, Q.AccidentYear COLLATE DATABASE_DEFAULT)  AccidentYear
					, COALESCE(E.InsurerCode  COLLATE DATABASE_DEFAULT,S.Insurer  COLLATE DATABASE_DEFAULT, PQ.Insurer  COLLATE DATABASE_DEFAULT, Q.TransactionInsurerCode COLLATE DATABASE_DEFAULT )  InsurerCode
					, COALESCE(E.BranchCode  COLLATE DATABASE_DEFAULT,S.Branch  COLLATE DATABASE_DEFAULT, PQ.Branch   COLLATE DATABASE_DEFAULT, Q.TransactionBranchCode COLLATE DATABASE_DEFAULT) BranchCode
					, COALESCE(E.L04  COLLATE DATABASE_DEFAULT,S.CatCode  COLLATE DATABASE_DEFAULT, PQ.CATCODE  COLLATE DATABASE_DEFAULT, Q.l04 COLLATE DATABASE_DEFAULT) CatCode
					, COALESCE(E.Lloydsflag, PQ.LloydsFlag, S.lloydsflag, Q.LloydsFlag) AS LloydsFlag
					, S.GrossUltimate
					, E.Paid_CAT AS PAID_ITD
					, E.OSLR_CAT AS OSLR_ITD
					, PQ.GrossIBNR AS PriorQuarterGrossIBNR
					, ISNULL(S.GrossUltimate,0)-  ISNULL(E.Paid_CAT,0)-ISNULL(E.OSLR_CAT,0) AS IBNR_ITD
					, ISNULL(Q.GrossIBNRChange,0) AS QTD_Monthly_IBNR_CHANGE
					, ISNULL(S.GrossUltimate,0)-  ISNULL(E.Paid_CAT,0)-ISNULL(E.OSLR_CAT,0)- ISNULL(Q.GrossIBNRChange,0) - ISNULL(PQ.GrossIBNR,0)  AS IBNR_CHANGE
					INTO #CHANGE_CAT
					 FROM (SELECT * FROM #ITD_Earning E WHERE ISNULL(E.Lloydsflag,0)=@LloydsFlag and ISNUMERIC(E.l04)=0 AND ISNULL(E.l04,'') <>''  ) E 
					FULL outer JOIN stg S ON
					 E.actuariallob=S.ReserveGroup COLLATE DATABASE_DEFAULT
					AND E.YearofAccount=S.YearofAccount  COLLATE DATABASE_DEFAULT
					AND E.AccidentYear=S.AccidentYear  COLLATE DATABASE_DEFAULT
					AND E.BranchCode=S.Branch COLLATE DATABASE_DEFAULT
					AND E.InsurerCode=S.Insurer  COLLATE DATABASE_DEFAULT
					AND E.L04=S.CatCode  COLLATE DATABASE_DEFAULT
					FULL outer JOIN (
							select 
								YearOfAccount
							   , AccidentYear
							   , ActuarialLob
							   , sum(GrossUltimate)GrossUltimate
							   , Insurer
							   , Branch
							   , LloydsFlag
							   , CATCODE
							   , sum(ClaimPaidUSD)ClaimPaidUSD
							   , sum(CededClaimPaidUSD)CededClaimPaidUSD
							   , sum(ClaimReserveUSD)ClaimReserveUSD
							   , sum(CededClaimReserveUSD)CededClaimReserveUSD
							   , sum(GrossIBNR)GrossIBNR
							   , sum(CededIBNR)CededIBNR
							   , sum(CededUltimate)CededUltimate
							   , 0 AdhocAllocationFlag
							   , sum(GrossIBNR_PriorQuarter) GrossIBNR_PriorQuarter
							   , sum(QuarterlyChange) QuarterlyChange
							   --, isnull(nullif(ADHOC_L10,'N/A'),'')ADHOC_L10
							   , sum(NonActuarialChange_CAT) NonActuarialChange_CAT					
							 FROM IBNR..Adjustments_Qtr_RI_CAT WHERE SUNPeriod=@PRIORQUARTER AND ISNULL(LloydsFlag,0)=@LloydsFlag
							 group by
								 YearOfAccount
							   , AccidentYear
							   , ActuarialLob
							   , Insurer
							   , Branch
							   , LloydsFlag
							   , CATCODE
							   --,isnull(nullif(ADHOC_L10,'N/A'),'')
					  ) PQ 
					ON 
						PQ.YearOfAccount=coalesce( E.YearofAccount COLLATE DATABASE_DEFAULT,S.YearofAccount COLLATE DATABASE_DEFAULT )  
					AND PQ.AccidentYear=coalesce(E.AccidentYear COLLATE DATABASE_DEFAULT,S.AccidentYear COLLATE DATABASE_DEFAULT) 
					AND PQ.ActuarialLob=coalesce(E.actuariallob  COLLATE DATABASE_DEFAULT,S.ReserveGroup  COLLATE DATABASE_DEFAULT )
					AND PQ.Insurer=coalesce(E.InsurerCode  COLLATE DATABASE_DEFAULT,S.Insurer  COLLATE DATABASE_DEFAULT ) 
					AND PQ.Branch=coalesce(E.BranchCode  COLLATE DATABASE_DEFAULT,S.Branch  COLLATE DATABASE_DEFAULT  ) 
					AND PQ.CATCODE=coalesce(E.l04  COLLATE DATABASE_DEFAULT,S.catcode  COLLATE DATABASE_DEFAULT ) 
					FULL outer JOIN  QTD Q ON 
						Q.ActuarialLOB=coalesce(E.actuariallob  COLLATE DATABASE_DEFAULT,S.ReserveGroup  COLLATE DATABASE_DEFAULT,PQ.ActuarialLob  COLLATE DATABASE_DEFAULT )  
					AND Q.TransactionInsurerCode=coalesce(E.InsurerCode  COLLATE DATABASE_DEFAULT,S.Insurer  COLLATE DATABASE_DEFAULT, PQ.Insurer  COLLATE DATABASE_DEFAULT ) 
					AND Q.TransactionBranchCode=coalesce(E.BranchCode  COLLATE DATABASE_DEFAULT,S.Branch  COLLATE DATABASE_DEFAULT, PQ.Branch   COLLATE DATABASE_DEFAULT)
					AND Q.l04= coalesce(E.l04  COLLATE DATABASE_DEFAULT,S.CatCode  COLLATE DATABASE_DEFAULT, PQ.CATCODE  COLLATE DATABASE_DEFAULT)
					AND Q.YearOfAccount=coalesce(E.YearofAccount COLLATE DATABASE_DEFAULT,S.YearofAccount COLLATE DATABASE_DEFAULT, PQ.YearOfAccount COLLATE DATABASE_DEFAULT ) 
					AND Q.AccidentYear=coalesce(E.AccidentYear COLLATE DATABASE_DEFAULT,S.AccidentYear COLLATE DATABASE_DEFAULT, PQ.AccidentYear  COLLATE DATABASE_DEFAULT); 


					DELETE FROM  IBNR..Adjustments_Qtr_RI_CAT WHERE SUNPeriod=@CURRENTQUARTER AND ISNULL(LloydsFlag,0)=@LloydsFlag AND AdhocAllocationFlag=0; 

					INSERT INTO IBNR..Adjustments_Qtr_RI_CAT
							( SubmitDate ,
							  ITDPeriod ,
							  SUNPeriod ,
							  YearOfAccount ,
							  AccidentYear ,
							  ActuarialLob ,
							  GrossUltimate ,
							  Insurer ,
							  Branch ,
							  LloydsFlag ,
							  CATCODE ,
							  ClaimPaidUSD ,
							  CededClaimPaidUSD ,
							  ClaimReserveUSD ,
							  CededClaimReserveUSD ,
							  GrossIBNR ,
							  CededIBNR ,
							  CededUltimate ,
							  AdhocAllocationFlag ,
							  GrossIBNR_PriorQuarter ,
							  NonActuarialChange_CAT,
							  QuarterlyChange 
				)


					SELECT GETDATE(),@CURRENTQUARTER,@CURRENTQUARTER,YearofAccount,AccidentYear, actuariallob, GrossUltimate, InsurerCode, BranchCode,LloydsFlag, catcode,PAID_ITD,0,OSLR_ITD,0,IBNR_ITD,0,0,0,PriorQuarterGrossIBNR
					, QTD_Monthly_IBNR_CHANGE
					,  IBNR_CHANGE 
					FROM #CHANGE_CAT
					WHERE ISNULL(LloydsFlag,0)=@LloydsFlag
					ORDER BY actuariallob, YearofAccount, AccidentYear, InsurerCode, BranchCode, catcode;
				
				DROP TABLE #CHANGE_CAT;

	
		END;

		DROP TABLE #ITD_Earning;
		DROP TABLE #QTD_IBNR_From_Earnings;

	END; 

	--ELSE
	--Begin AdhocAllocationFlag logic
	--BEGIN

	--forced allocations (either adhoc 1 for prior period or regular)
	
		IF @TableOption='Non Cat' AND @PolicySource in ('RI') and @LloydsFlag=1
		BEGIN


			DELETE  FROM ibnr.[dbo].[Adjustments_Qtr_RI] where AdhocAllocationFlag =IIF(@AdhocAllocationFlag=0,2,@AdhocAllocationFlag) -- treat forced allocations that are non adhoc as 2
			 and SUNPeriod=@CURRENTQUARTER and LloydsFlag=1	
			AND ( ISNULL(ADHOC_L04,'')<>''OR AdhocAllocationFlag=1 );

			INSERT INTO [dbo].[Adjustments_Qtr_RI]
			   (
					[SubmitDate]
				   ,[ITDPeriod]
				   ,[SUNPeriod]
				   ,[YearOfAccount]
				   ,[AccidentYear]
				   ,[LloydsFlag]
				   ,[ActuarialLob]
				   ,[GrossUltimate]
				   ,[ClaimPaidUSD]
				   ,[CededClaimPaidUSD]
				   ,[ClaimReserveUSD]
				   ,[CededClaimReserveUSD]
				   ,[GrossIBNR]
				   ,[CededIBNR]
				   ,[CededUltimate]
				   ,[AdhocAllocationFlag]
				   ,[EarningUSD]
				   ,[GrossIBNR_PriorQuarter]
				   ,[NonActuarialChange]
				   ,[NonActuarialChange_CAT]
				   ,[QuarterlyChange]
				   ,[ADHOC_L04]
				   ,[ADHOC_L10]
			   )

				SELECT
				getdate() as SubmitDate,
				@MonthIBNRDatePeriod as ITDPeriod,
				@CURRENTQUARTER as SunPeriod,
				YearofAccount,
				COALESCE ( NULLIF(ADHOC_L04,''), YearOfAccount) AS [AccidentYear],
				1 as  Lloydsflag,
				ReserveGroup as ActuarialLob,
				ISNULL(GrossUltimate,0) as GrossUltimate,
				0 as ClaimPaidUSD,
				0 as CededClaimReserve,
				0 ClaimReserve,
				0 as CededClaimPaidUSD,
				ISNULL(GrossUltimate,0) as IBNR,
				0  as CededIBNR,
				ISNULL(CededUltimate,0) as CededUltimate,
				IIF(AdhocAllocationFlag=0,2,AdhocAllocationFlag) AdhocAllocationFlag,
				0 AS earningsUSD,
				0 AS grossIBNR_PriorQuarter,
				0,
				0,
				ISNULL(GrossUltimate,0) as [QuarterlyChange],
				ADHOC_L04,
				ADHOC_L10
				FROM ibnr..[stg_ADJ_RI_Non_Cat_Lloyds] 
				where AdhocAllocationFlag=@AdhocAllocationFlag
				and adjperiod=@CURRENTQUARTER_SLASH
				AND ( ISNULL(ADHOC_L04,'')<>'' OR AdhocAllocationFlag=1 );

		END; 
		 
		IF @TableOption='Non Cat' AND @PolicySource in ('RI') and @LloydsFlag=0
		BEGIN

			DELETE  FROM ibnr.[dbo].[Adjustments_Qtr_RI] where AdhocAllocationFlag =IIF(@AdhocAllocationFlag=0,2,@AdhocAllocationFlag)  -- treat forced allocations that are non adhoc as 2
			AND SUNPeriod=@CURRENTQUARTER and LloydsFlag=0	
			AND ( ISNULL(ADHOC_L04,'')<>''OR AdhocAllocationFlag=1 );

			INSERT INTO [dbo].[Adjustments_Qtr_RI]
			   (	[SubmitDate]
				   ,[ITDPeriod]
				   ,[SUNPeriod]
				   ,[YearOfAccount]
				   ,[AccidentYear]
				   ,[LloydsFlag]
				   ,[ActuarialLob]
				   ,[GrossUltimate]
				   ,[ClaimPaidUSD]
				   ,[CededClaimPaidUSD]
				   ,[ClaimReserveUSD]
				   ,[CededClaimReserveUSD]
				   ,[GrossIBNR]
				   ,[CededIBNR]
				   ,[CededUltimate]
				   ,[AdhocAllocationFlag]
				   ,[EarningUSD]
				   ,[GrossIBNR_PriorQuarter]
				   ,[NonActuarialChange]
				   ,[NonActuarialChange_CAT]
				   ,[QuarterlyChange]
				   ,[ADHOC_L04]
				   ,[ADHOC_L10]
			   )

			SELECT 
			getdate() as SubmitDate,
			@MonthIBNRDatePeriod as ITDPeriod,
			@CURRENTQUARTER as SunPeriod,
			YearofAccount,
			COALESCE ( NULLIF(ADHOC_L04,''), YearOfAccount) AS [AccidentYear],
			0 as  Lloydsflag,
			ReserveGroup as ActuarialLob,
			ISNULL(GrossUltimate,0) as GrossUltimate,
			0 as ClaimPaidUSD,
			0 as CededClaimReserve,
			0 ClaimReserve,
			0 as CededClaimPaidUSD,
			ISNULL(GrossUltimate,0) as IBNR,
			0  as CededIBNR,
			ISNULL(CededUltimate,0) as CededUltimate,
			IIF(AdhocAllocationFlag=0,2,AdhocAllocationFlag),
			0 AS EarningsUSD,
			0,
			0,
			0,
			ISNULL(GrossUltimate,0) as [QuarterlyChange],
			ADHOC_L04,
			ADHOC_L10
			 FROM ibnr.dbo.stg_ADJ_RI_Non_Cat 
			 where AdhocAllocationFlag=@AdhocAllocationFlag and  ADJPeriod=@CURRENTQUARTER_SLASH
			 AND ( ISNULL(ADHOC_L04,'')<>''OR AdhocAllocationFlag=1 );

		END;

		IF @TableOption='Cat' AND @PolicySource in ('RI') and @LloydsFlag=0
		BEGIN
			DELETE  FROM ibnr.[dbo].[Adjustments_Qtr_RI_CAT] where AdhocAllocationFlag =IIF(@AdhocAllocationFlag=0,2,@AdhocAllocationFlag) and SUNPeriod=@CURRENTQUARTER and LloydsFlag=0	
			AND ( ISNULL(ADHOC_L10,'')<>''OR AdhocAllocationFlag=1 );

			INSERT INTO ibnr.[dbo].[Adjustments_Qtr_RI_CAT]
			(	   
					SubmitDate ,
					ITDPeriod ,
					SUNPeriod ,
					YearOfAccount ,
					AccidentYear ,
					ActuarialLob ,
					GrossUltimate ,
					Insurer ,
					Branch ,
					LloydsFlag ,
					CATCODE ,
					ClaimPaidUSD ,
					CededClaimPaidUSD ,
					ClaimReserveUSD ,
					CededClaimReserveUSD ,
					GrossIBNR ,
					CededIBNR ,
					CededUltimate ,
					AdhocAllocationFlag ,
					GrossIBNR_PriorQuarter,
					NonActuarialChange_CAT,
					QuarterlyChange,
					ADHOC_L10
			 )
			 SELECT 
			   [UploadDate]
			  ,@MonthIBNRDatePeriod as ITDPeriod
			  ,@CURRENTQUARTER as SunPeriod
			  ,[YearofAccount]
			  ,[AccidentYear]
			  ,[ReserveGroup]
			  ,[GrossUltimate]
			  ,[Insurer]
			  ,[Branch]
			  ,0 as [LloydsFlag]
			  ,[CatCode]
			  ,0 as [ClaimPaidUSD]
			  ,0 as [CededClaimPaidUSD]
			  ,0 as [ClaimReserveUSD]
			  ,0 as [CededClaimReserveUSD]
		      , [GrossUltimate] as  [GrossIBNR]
			  , 0 as [CededIBNR]
			  ,0
			  ,IIF(AdhocAllocationFlag=0,2,AdhocAllocationFlag)
			  ,0
			  ,0
			  , [GrossUltimate] as  [GrossIBNR]
			  ,ADHOC_L10
			  FROM 
			ibnr.[dbo].[stg_ADJ_RI_Cat]
			 where AdhocAllocationFlag=@AdhocAllocationFlag and  ADJPeriod=@CURRENTQUARTER_SLASH
			 AND ( ISNULL(ADHOC_L10,'')<>''OR AdhocAllocationFlag=1 );

		END;

		IF @TableOption='Cat' AND @PolicySource in ('RI') and @LloydsFlag=1
		BEGIN
			DELETE  FROM ibnr.[dbo].[Adjustments_Qtr_RI_CAT] where AdhocAllocationFlag =IIF(@AdhocAllocationFlag=0,2,@AdhocAllocationFlag) and SUNPeriod=@CURRENTQUARTER and LloydsFlag=1	
			AND ( ISNULL(ADHOC_L10,'')<>''OR AdhocAllocationFlag=1 );

			INSERT INTO ibnr.[dbo].[Adjustments_Qtr_RI_CAT]
			(	   
					SubmitDate ,
					ITDPeriod ,
					SUNPeriod ,
					YearOfAccount ,
					AccidentYear ,
					ActuarialLob ,
					GrossUltimate ,
					Insurer ,
					Branch ,
					LloydsFlag ,
					CATCODE ,
					ClaimPaidUSD ,
					CededClaimPaidUSD ,
					ClaimReserveUSD ,
					CededClaimReserveUSD ,
					GrossIBNR ,
					CededIBNR ,
					CededUltimate ,
					AdhocAllocationFlag ,
					GrossIBNR_PriorQuarter ,
					NonActuarialChange_CAT,
					QuarterlyChange,
					ADHOC_L10
			 )
			SELECT 
				  [UploadDate]
				  ,@MonthIBNRDatePeriod as ITDPeriod
				  ,@CURRENTQUARTER as SunPeriod
				  ,[YearOfAccount]
				  ,[AccidentYear]
				  ,[ReserveGroup]
				  ,[GrossUltimate]
				  ,[Insurer]
				  ,[Branch]
				  ,1
				  ,[CatCode]
				  ,0 as [ClaimPaidUSD]
				  ,0 as [CededClaimPaidUSD]
				  ,0 as [ClaimReserveUSD]
				  ,0 as [CededClaimReserveUSD]
				  ,[GrossUltimate] as [GrossIBNR]
				  ,0 as [CededIBNR]
				  ,0
				  ,IIF(AdhocAllocationFlag=0,2,AdhocAllocationFlag) 
				  ,0
				  ,0
				  ,GrossUltimate
				  ,ADHOC_L10
			  FROM [IBNR].[dbo].[stg_ADJ_RI_Cat_Lloyds]
			   where AdhocAllocationFlag=@AdhocAllocationFlag and  ADJPeriod=@CURRENTQUARTER_SLASH
			   	AND ( ISNULL(ADHOC_L10,'')<>''OR AdhocAllocationFlag=1 );

		END;
			
	--END
 END;

