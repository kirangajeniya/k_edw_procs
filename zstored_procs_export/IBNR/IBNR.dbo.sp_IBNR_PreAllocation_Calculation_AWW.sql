-- Database: IBNR
-- Schema: dbo
-- Procedure: sp_IBNR_PreAllocation_Calculation_AWW

-- sp_IBNR_PreAllocation_Calculation_AWW '2014/09','USA','Non-Cat',0
CREATE PROC dbo.sp_IBNR_PreAllocation_Calculation_AWW
	@Period VARCHAR(7), -- Expects format of 'YYYY/MM' as input
	@MasterRegion VARCHAR(25), -- Expects USA or INT only
	@TableOption VARCHAR(50), -- Expect CAT or Non CAT
	@AdhocAllocationFlag SMALLINT=0 -- Expects 1 for adhoc otherwise defaults to 0 (regular allocation)
AS 

	/*****************************************************************************
	**		Name:	dbo.sp_IBNR_PreAllocation_Calculation_AWW
	**		Desc:	Using Incurred ITD amounts and submitted ultimate values from users
					calculate the starting balance IBNR that is to be allocated
	**		Tables:  
	**			dbo.Adjustments_QTR
	**			dbo.Adjustments_QTR_INT_CAT
	**			dbo.Adjustments_QTR_US_CAT

	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		09/04/2013	Gray Eastaugh	Initial verstion
	**		11/28/2014	Gray Eastaugh	Update to use new combined history change table and adhoc allocation addition
	--		02-19-2016	Gray Eastaugh	Update to fix issue with ultimates joining to losses for master/affiliate (doubling where there is both)
			2018-02-20	Gray Eastaugh	Update to include Period for loss  join as the loss table is no longer being created via a select into )r
	**
	******************************************************************************/

BEGIN

DECLARE @AllocationSource VARCHAR(10)
SELECT @AllocationSource=CASE WHEN @MasterRegion='USA' THEN 'AWW Usa' WHEN @MasterRegion='INT' THEN 'AWW Int' ELSE 'ERROR' END

IF @MasterRegion NOT IN ('USA','INT') 
	BEGIN
		-- Needs to be one or the other - exit this proc and don't do anything
		COMMIT
		PRINT 'INVALID Master Region entered - only USA or INT are allowed'
		RETURN
		
	END

-- Check to see if this is a 'pre-run' before the actual quarter end
-- if it is a pre-run then the Period variable needs to be adjusted to only use 
-- data that is available for Earnings and Claims

DECLARE @CurrentDatePeriod VARCHAR(7)  -- This is the 'real' date to use for claim or earnings based calcs
SELECT @CurrentDatePeriod=MAX(SunPeriod) FROM IBNR.dbo.IBNR_WorkTable_Monthly_Final -- The last month that we have run Monthly IBNR Process
SET @CurrentDatePeriod=LEFT(@CurrentDatePeriod,4) + '/' + RIGHT(@CurrentDatePeriod,2)

IF @Period<@CurrentDatePeriod  
  BEGIN
	SET @CurrentDatePeriod=@Period	
  END

SELECT @CurrentDatePeriod
-- Run the ITD paid and case calculation as these values are needed to calculate the 
-- starting IBNR before allocation starts
IF  @AdhocAllocationFlag=0
BEGIN
	EXEC IBNR.dbo.sp_IBNR_ITD_Incurred_Build @CurrentDatePeriod
END

-- Initial Setup of Table for QTR Loss/CatLoss
-- should be run at the same time as the IBNR calc so that the claim incurreds are in synch
DECLARE @Period_Start_Month VARCHAR(10)
SELECT @Period_Start_Month=CASE	
							WHEN RIGHT(@CurrentDatePeriod,2) IN ('01','02','03') THEN LEFT(@CurrentDatePeriod,5) + '01'
							WHEN RIGHT(@CurrentDatePeriod,2) IN ('04','05','06') THEN LEFT(@CurrentDatePeriod,5) + '04'
							WHEN RIGHT(@CurrentDatePeriod,2) IN ('07','08','09') THEN LEFT(@CurrentDatePeriod,5) + '07'
							WHEN RIGHT(@CurrentDatePeriod,2) IN ('10','11','12') THEN LEFT(@CurrentDatePeriod,5) + '10'
							END 

DECLARE @PeriodFormat VARCHAR(7)
SET @PeriodFormat=REPLACE(@Period,'/','0')

IF  @AdhocAllocationFlag=0
BEGIN
	EXEC IBNR.dbo.spCreate_QTR_Loss_Summary_OC @Period_Start_Month, @CurrentDatePeriod, @PeriodFormat
END

---------------------------------------------------------------------------
-- Determine which version of ULTIMATES the IBNR is to be calculated from 
---------------------------------------------------------------------------


DECLARE @Current_AccidentYear VARCHAR(4)
DECLARE @Previous_QTR VARCHAR(10)
DECLARE @Start_Prior_Period VARCHAR(10)

DECLARE @Current_QTR VARCHAR(10)
SET @Current_QTR=REPLACE(@CurrentDatePeriod,'/','0') -- Convert the period to SunPeriod format

SET @Current_AccidentYear=LEFT(@Period,4)


SET NOCOUNT ON

	IF @TableOption='Non-Cat' AND @AdhocAllocationFlag=0  -- AWW INT/USA Non-Cat Regular Allocation
		BEGIN
	PRINT 'Running Non-Cat AWW'
			-- Keep a copy of the prior version in case of error and the need to manually recall the data
			INSERT INTO IBNR.dbo.Adjustments_Qtr_AWW_Deleted
				(Deleted_Date,Adj_Qtr_ID, Adj_Qtr_SubmitDate, Adj_Qtr_Period, Adj_Qtr_Accident_Year, Adj_Qtr_Reserve_Group, Adj_Qtr_Gross_IBNR, Adj_Qtr_Ceded_IBNR, MasterRegion,AdhocAllocationFlag,
				 GrossResUSDFX,GrossPaidUSD,	CededResUSDFX,CededPaidUSD,	GrossUltimate,	CededUltimate,CAY_PriorQTR_GrossChanges , CAY_PriorQTR_CededChanges, 
				 GrossAccruedUltimate, CededAccruedUltimate
				)
			SELECT 
				GETDATE(),Adj_Qtr_ID, Adj_Qtr_SubmitDate, Adj_Qtr_Period, Adj_Qtr_Accident_Year, Adj_Qtr_Reserve_Group, Adj_Qtr_Gross_IBNR, Adj_Qtr_Ceded_IBNR, MasterRegion,0 AS AdhocAllocationFlag,
				GrossResUSDFX,GrossPaidUSD,	CededResUSDFX,CededPaidUSD,	GrossUltimate,	CededUltimate,CAY_PriorQTR_GrossChanges , CAY_PriorQTR_CededChanges,
				GrossAccruedUltimate, CededAccruedUltimate
			FROM
				IBNR.dbo.Adjustments_Qtr_AWW WHERE MasterRegion=@MasterRegion and Adj_Qtr_Period=@Period AND AdhocAllocationFlag=0
			
			-- Delete the existing data if it exists before inserting the new calculate data
			DELETE IBNR.dbo.Adjustments_Qtr_AWW WHERE MasterRegion=@MasterRegion and Adj_Qtr_Period=@Period AND ISNULL(AdhocAllocationFlag,0)=0

		
			-- Calculate and insert the IBNR for accident years prior to the current 
			INSERT INTO IBNR.dbo.Adjustments_Qtr_AWW
			(
			Adj_Qtr_SubmitDate, 
			Adj_Qtr_Period, 
			Adj_Qtr_Accident_Year, 
			Adj_Qtr_Reserve_Group, 
			Adj_Qtr_Gross_IBNR, 
			Adj_Qtr_Ceded_IBNR, 
			MasterRegion,
			AdhocAllocationFlag,
			GrossResUSDFX,
			GrossPaidUSD,
			CededResUSDFX,
			CededPaidUSD,
			GrossUltimate,
			CededUltimate				
			)
			SELECT
				GETDATE() as Adj_Qtr_SubmitDate, 
				@Period as Adj_Qtr_Period, 
				T1.[AccidentYear] as Adj_Qtr_Accident_Year, 
				T1.[ReserveGroup] as Adj_Qtr_Reserve_Group, 
				ISNULL(SUM(cast([GrossUltimate] as float)),0) - ISNULL(SUM(ISNULL(T2.ClaimReserveUSD_FX,0)),0) - ISNULL(SUM(ISNULL(T2.ClaimPaidUSD,0)),0)  as Adj_Qtr_Gross_IBNR, 
				ISNULL(SUM(ISNULL(cast([CededUltimate] as FLOAT),0)),0) + ISNULL(SUM(ISNULL(T2.ClaimReserve_RI_USD_FX,0)),0) + ISNULL(SUM(ISNULL(T2.ClaimPaidRIUSD,0)),0) as Adj_Qtr_Ceded_IBNR, 
				@MasterRegion as MasterRegion,
				0 AS AdhocAllocationFlag ,
				ISNULL(SUM(ISNULL(T2.ClaimReserveUSD_FX,0)),0) as GrossResUSDFX,
				ISNULL(SUM(ISNULL(T2.ClaimPaidUSD,0)),0) AS GrossPaidUSD,
				(ISNULL(SUM(ISNULL(T2.ClaimReserve_RI_USD_FX,0)),0) * -1) CededResUSDFX,
				(ISNULL(SUM(ISNULL(T2.ClaimPaidRIUSD,0)),0) * -1) AS CededPaidUSD,
				ISNULL(SUM(cast([GrossUltimate] as float)),0) AS GrossUltimate,
				ISNULL(SUM(ISNULL(cast([CededUltimate] as FLOAT),0)),0) AS CededUltimate				
			FROM
				(SELECT * FROM IBNR.dbo.stg_ADJ_AWW 
					WHERE ADJPeriod=@Period
							AND AccidentYear<>@Current_AccidentYear
							AND ISNULL(AdhocAllocationFlag,0)=0
							AND MasterRegion=@MasterRegion
				 )T1 LEFT OUTER JOIN
				(SELECT 
					ActuarialLob, AccidentYear, 
					SUM(ClaimReserveUSD_FX) AS ClaimReserveUSD_FX, SUM(ClaimPaidUSD) AS ClaimPaidUSD ,
					SUM(ClaimReserve_RI_USD_FX) AS ClaimReserve_RI_USD_FX, SUM(ClaimPaidRIUSD) AS  ClaimPaidRIUSD,
					SUM(ClaimReserveUSD) AS ClaimReserveUSD
						FROM IBNR.dbo.IBNR_WorkTable_ITD_Final 
						WHERE AllocationSource=@AllocationSource AND SunPeriod=REPLACE(@CurrentDatePeriod,'/','0')
					GROUP BY ActuarialLob, AccidentYear
				) T2 ON 
					t1.[reservegroup]=t2.ActuarialLOB collate database_default AND
					t1.[AccidentYear]=T2.AccidentYear 
			GROUP BY 
				T1.[ReserveGroup],
				T1.[AccidentYear]
			order by 
				T1.[ReserveGroup],
				T1.[AccidentYear]


			-- Begining of the current accident year IBNR calcualtion
			-- Get the losses for the current accident year
			SELECT
				ActuarialLOB,
				SUM(ISNULL(ClaimReserveUSD,0)) as ClaimReserveUSD,
				SUM(ISNULL(ClaimPaidUSD,0)) as ClaimPaidUSD, 
				SUM(ISNULL(ClaimReserveRI_USD,0)) as ClaimReserveRI_USD,
				SUM(ISNULL(ClaimPaidRI_USD,0)) as ClaimPaidRI_USD
			INTO
				#tmpCurrentQTR_Loss
			FROM
		(
			SELECT
				ActuarialLOB,
				SUM(ISNULL(ClaimReserveUSD_FX,0)) as ClaimReserveUSD,
				SUM(ISNULL(ClaimPaidUSD,0)) as ClaimPaidUSD, 
				SUM(ISNULL(ClaimReserve_RI_USD_FX,0)) as ClaimReserveRI_USD,
				SUM(ISNULL(ClaimPaidRIUSD,0)) as ClaimPaidRI_USD
			FROM	
				IBNR.dbo.IBNR_WorkTable_ITD_Final 
			WHERE 
				ISNULL(CatCode,'-9999')='-9999'
				AND AccidentYear=@Current_AccidentYear
				AND AllocationSource=@AllocationSource
				AND SunPeriod=REPLACE(@CurrentDatePeriod,'/','0')
			GROUP BY 
				ActuarialLOB
UNION ALL
			SELECT
				ActuarialLOB,
				SUM(ISNULL(ClaimReserveUSD_FX,0)) as ClaimReserveUSD,
				SUM(ISNULL(ClaimPaidUSD,0)) as ClaimPaidUSD, 
				SUM(ISNULL(ClaimReserve_RI_USD_FX,0)) as ClaimReserveRI_USD,
				SUM(ISNULL(ClaimPaidRIUSD,0)) as ClaimPaidRI_USD
			FROM	
				IBNR.dbo.IBNR_WorkTable_ITD_Final_LloydsDirect 
			WHERE 
				AccidentYear=@Current_AccidentYear
				AND ISNULL(AWWFlag,'N')='Y'
				AND MasterRegion=@MasterRegion
				AND SunPeriod=@PeriodFormat 
				AND ITDPeriod=REPLACE(@CurrentDatePeriod,'/','0')
			GROUP BY 
				ActuarialLOB
) T1
GROUP BY ActuarialLOB
			ORDER BY
				ActuarialLOB

			-- Get the Accrued Ultimate values  
			SELECT
				ActuarialLob,
				SUM(Accrued_GrossIBNR) as GrossAccruedUltimate,
				SUM(Accrued_CededIBNR) as CededAccruedUltimate,
				SUM(EarnPremUSD) as EP
			INTO 
				#tmpCurrentQTR_AccruedUltimate
			FROM
				IBNR.dbo.IBNR_WorkTable_Monthly_Final
			WHERE
				SunPeriod=@Current_QTR
				AND AccidentYear=@Current_AccidentYear
				AND AllocationSource=@AllocationSource
			GROUP BY
				ActuarialLOB
				
			-- Get the prior quater changes
			SELECT
				ActuarialLob,
				ISNULL(SUM(GrossIBNRQtrChange),0) as GrossChange_PreviousQTR,
				ISNULL(SUM(CededIBNRQtrChange),0) as CededChange_PreviousQTR
			INTO
				#tmpPreviousQTR_Changes
			FROM
				IBNR.dbo.IBNR_History_Direct_Changes T1 
			WHERE
				T1.SunPeriod<@Current_QTR AND AccidentYear=@Current_AccidentYear
				AND AllocationSource=@AllocationSource
--				AND ISNULL(AwwFlag,'N')='Y'
--				AND MasterRegion=@MasterRegion
			GROUP BY 
				ActuarialLOB 

			INSERT INTO ibnr.dbo.Adjustments_Qtr_AWW
				(
				Adj_Qtr_SubmitDate, 
				Adj_Qtr_Period, 
				Adj_Qtr_Accident_Year, 
				Adj_Qtr_Reserve_Group, 
				Adj_Qtr_Gross_IBNR, 
				Adj_Qtr_Ceded_IBNR, 
				MasterRegion,
				AdhocAllocationFlag,
				GrossResUSDFX,
				GrossPaidUSD,
				CededResUSDFX,
				CededPaidUSD,
				GrossUltimate,
				CededUltimate,
				CAY_PriorQTR_GrossChanges,
				CAY_PriorQTR_CededChanges,
				GrossAccruedUltimate, 
				CededAccruedUltimate
				)
			SELECT
				GETDATE() as Adj_Qtr_SubmitDate, 
				@Period as Adj_Qtr_Period, 
				T5.[AccidentYear] as Adj_Qtr_Accident_Year, 
				T5.[ReserveGroup] Adj_Qtr_Reserve_Group, 
				SUM(ISNULL(GrossAccruedUltimate,0)) - SUM(ISNULL(ClaimReserveUSD,0)) - SUM(ISNULL(ClaimPaidUSD,0)) + SUM(ISNULL(GrossChange_PreviousQTR,0)) + SUM(ISNULL(T5.GrossUltimate,0)) as GrossIBNR_Calc,
				(SUM(ISNULL(CededAccruedUltimate,0)) * -1) - (SUM(ISNULL(ClaimReserveRI_USD,0)) * -1) - (SUM(ISNULL(ClaimPaidRI_USD,0)) * -1) + SUM(ISNULL(CededChange_PreviousQTR,0)) + SUM(ISNULL(T5.CededUltimate,0)) as CededIBNR_Calc,
				@MasterRegion as Region	,
				0 AS AdhocAllocationFlag,
				SUM(ISNULL(ClaimReserveUSD,0)) AS GrossResUSDFX,
				SUM(ISNULL(ClaimPaidUSD,0)) AS GrossPaidUSD,
				(SUM(ISNULL(ClaimReserveRI_USD,0)) * -1) AS CededResUSDFX,
				(SUM(ISNULL(ClaimPaidRI_USD,0)) * -1) AS CededPaidUSD,
				SUM(ISNULL(T5.GrossUltimate,0)) AS GrossUltimate,
				SUM(ISNULL(T5.CededUltimate,0)) AS CededUltimate,				
				SUM(ISNULL(GrossChange_PreviousQTR,0)) AS CAY_PriorQTR_GrossChanges,
				SUM(ISNULL(CededChange_PreviousQTR,0)) AS CAY_PriorQTR_CededChanges,
				SUM(ISNULL(GrossAccruedUltimate,0)) AS GrossAccruedUltimate, 
				(SUM(ISNULL(CededAccruedUltimate,0)) * -1) AS CededAccruedUltimate
			FROM
				(SELECT * FROM IBNR.dbo.stg_ADJ_AWW
					WHERE 
						ADJPeriod=@Period 
						AND AccidentYear=@Current_AccidentYear
						AND MasterRegion=@MasterRegion
						) T5 LEFT OUTER JOIN
				#tmpCurrentQTR_AccruedUltimate T1 ON
					T5.ReserveGroup=T1.ActuarialLob collate database_default LEFT OUTER JOIN
				#tmpPreviousQTR_Changes T2 ON
					T5.ReserveGroup=T2.ActuarialLob collate database_default LEFT OUTER JOIN
				#tmpCurrentQTR_Loss T3 ON
					T5.ReserveGroup=T3.ActuarialLob collate database_default 
			GROUP BY
				T5.AccidentYear,
				T5.ReserveGroup
			ORDER BY 2,1
		END  -- USA Non Cat AWW





	IF @TableOption='Non-Cat' AND @AdhocAllocationFlag=1  -- AWW INT/USA Non-Cat ADHOC Allocation	
	BEGIN
			INSERT INTO IBNR.dbo.Adjustments_Qtr_AWW_Deleted
				(Deleted_Date,Adj_Qtr_ID, Adj_Qtr_SubmitDate, Adj_Qtr_Period, Adj_Qtr_Accident_Year, Adj_Qtr_Reserve_Group, Adj_Qtr_Gross_IBNR, Adj_Qtr_Ceded_IBNR, MasterRegion,AdhocAllocationFlag,
				 GrossUltimate,	CededUltimate )
			SELECT 
				GETDATE(),Adj_Qtr_ID, Adj_Qtr_SubmitDate, Adj_Qtr_Period, Adj_Qtr_Accident_Year, Adj_Qtr_Reserve_Group, Adj_Qtr_Gross_IBNR, Adj_Qtr_Ceded_IBNR, MasterRegion,1 AS AdhocAllocationFlag,
				GrossUltimate,	CededUltimate
			FROM
				IBNR.dbo.Adjustments_Qtr_AWW 
			WHERE 
				MasterRegion=@MasterRegion and Adj_Qtr_Period=@Period AND ISNULL(AdhocAllocationFlag,0)=1
		
			DELETE IBNR.dbo.Adjustments_Qtr_AWW WHERE MasterRegion=@MasterRegion and Adj_Qtr_Period=@Period AND ISNULL(AdhocAllocationFlag,0)=1
			
		INSERT INTO ibnr.dbo.Adjustments_Qtr_AWW
			(
			Adj_Qtr_SubmitDate, 
			Adj_Qtr_Period, 
			Adj_Qtr_Accident_Year, 
			Adj_Qtr_Reserve_Group, 
			Adj_Qtr_Gross_IBNR, 
			Adj_Qtr_Ceded_IBNR, 
			MasterRegion	,
			AdhocAllocationFlag,
			GrossUltimate,
			CededUltimate
			)
		SELECT
			GETDATE() as Adj_Qtr_SubmitDate, 
			@Period as Adj_Qtr_Period, 
			T1.[AccidentYear] as Adj_Qtr_Accident_Year, 
			T1.[ReserveGroup] Adj_Qtr_Reserve_Group, 
			ISNULL(SUM(cast([GrossUltimate] as float)),0)  as Adj_Qtr_Gross_IBNR, 
			ISNULL(SUM(cast([CededUltimate] as FLOAT)),0) as Adj_Qtr_Ceded_IBNR, 
			@MasterRegion as Region	,
			1 AS AdhocAllocationFlag,
			ISNULL(SUM(cast([GrossUltimate] as float)),0)  as GrossUltimate, 
			ISNULL(SUM(cast([CededUltimate] as FLOAT)),0) as CededUltimate
		FROM 
			IBNR.dbo.stg_ADJ_AWW T1
		WHERE 
			T1.ADJPeriod=@Period 
			AND MasterRegion=@MasterRegion
			AND ISNULL(AdhocAllocationFlag,0)=1
		GROUP BY 
			T1.[ReserveGroup],
			T1.[AccidentYear]
		order by 
			T1.[ReserveGroup],
			T1.[AccidentYear]
	END






END						


