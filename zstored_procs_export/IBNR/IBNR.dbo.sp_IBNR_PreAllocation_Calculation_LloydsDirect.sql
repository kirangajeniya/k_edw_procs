-- Database: IBNR
-- Schema: dbo
-- Procedure: sp_IBNR_PreAllocation_Calculation_LloydsDirect


-- sp_IBNR_PreAllocation_Calculation_LloydsDirect '2020/06','Lloyds Direct Non-Cat','USA',0
CREATE PROC dbo.sp_IBNR_PreAllocation_Calculation_LloydsDirect
	@Period VARCHAR(7), -- Expects format of 'YYYY/MM' as input
	@TableOption VARCHAR(50),
	@MasterRegion VARCHAR(10)=NULL,
	@AdhocAllocationFlag SMALLINT=0 -- Defaults to 0, use 1 for an adhoc allocation 
AS 

	/*****************************************************************************
	**		Name:	dbo.sp_IBNR_PreAllocation_Calculation_LloydsDIrect
	**		Desc:	Using Incurred ITD amounts and submitted ultimate values from users
					calculate the starting balance IBNR that is to be allocated
	**		Tables:  
	**			dbo.Adjustments_QTR
	**			dbo.Adjustments_QTR_INT_CAT
	**			dbo.Adjustments_QTR_US_CAT

	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		01/16/2014	Gray Eastaugh	Initial verstion
	**		04/04/2014  Gray Eastaugh	Update for last month end check to include isnull for LloydsFlag
			04/11/2014	Gray Eastaugh	Update for month check to only pick the same month or lower (used for testing scenarios of rerunning prior periods)
			12/18/2014	Gray Eastaugh	Update for adhoc allocation and for the change to use history table to get current accident year changes
			2017-09-06	Gray Eastaugh	Update for addition of Lloyds Bermuda (US) allocation stream
			2017-12-21	Gray Eastaugh	Bug fixes for current AY CAT logic
			2020-06-08	Gray Eastaugh	Update to QTR processing to facilitate actuarial close only on Q2 and Q4
	**
	******************************************************************************/

		
BEGIN

DECLARE @AllocationSource VARCHAR(10)=CASE WHEN @MasterRegion='USA' THEN 'Lloyds US' ELSE 'Lloyds' END  

-- Check to see if this is a 'pre-run' before the actual quarter end
-- if it is a pre-run then the Period variable needs to be adjusted to only use 
-- data that is available for Earnings and Claims

DECLARE @CurrentDatePeriod VARCHAR(7)  -- This is the 'real' date to use for claim or earnings based calc
SELECT @CurrentDatePeriod= MAX(SunPeriod) FROM IBNR.dbo.IBNR_WorkTable_Monthly_Final WHERE ISNULL(LloydsFlag,0)=1 AND SunPeriod<=REPLACE(@Period,'/','0') -- The last month that we have run Monthly IBNR Process
SET @CurrentDatePeriod=LEFT(@CurrentDatePeriod,4) + '/' + RIGHT(@CurrentDatePeriod,2)

IF @Period<@CurrentDatePeriod  
  BEGIN
	SET @CurrentDatePeriod=@Period	
  END

IF @AdhocAllocationFlag<>1
BEGIN
	-- Run the ITD paid and case calculation as these values are needed to calculate the 
	-- starting IBNR before allocation starts
	EXEC IBNR.dbo.sp_IBNR_ITD_Incurred_Build_LloydsDirect @CurrentDatePeriod, @Period
END

-- Initial Setup of Table for QTR Loss/CatLoss
-- should be run at the same time as the IBNR calc so that the claim incurreds are in synch
DECLARE @Period_Start_Month VARCHAR(10)
/*		-- REMOVED JUne 8th 2020 for Q2 and Q4 close only.  Prior quarter is now determined to be the prior '2' quarters when run for Q2 and Q4
SELECT @Period_Start_Month=CASE	
							WHEN RIGHT(@CurrentDatePeriod,2) IN ('01','02','03') THEN LEFT(@CurrentDatePeriod,5) + '01'
							WHEN RIGHT(@CurrentDatePeriod,2) IN ('04','05','06') THEN LEFT(@CurrentDatePeriod,5) + '04'
							WHEN RIGHT(@CurrentDatePeriod,2) IN ('07','08','09') THEN LEFT(@CurrentDatePeriod,5) + '07'
							WHEN RIGHT(@CurrentDatePeriod,2) IN ('10','11','12') THEN LEFT(@CurrentDatePeriod,5) + '10'
							END 

*/
SELECT @Period_Start_Month=CASE	
							WHEN RIGHT(@CurrentDatePeriod,2) IN ('01','02','03','04','05','06') THEN LEFT(@CurrentDatePeriod,5) + '01'	-- Pick up everything between Jan-June
							WHEN RIGHT(@CurrentDatePeriod,2) IN ('07','08','09','10','11','12') THEN LEFT(@CurrentDatePeriod,5) + '07'	-- Pick up everything from July - Dec
							END 



DECLARE @PeriodFormat VARCHAR(7)
SET @PeriodFormat=REPLACE(@Period,'/','0')
SELECT @CurrentDatePeriod,@PeriodFormat

IF @AdhocAllocationFlag<>1
BEGIN
	EXEC IBNR.dbo.spCreate_QTR_Loss_Summary_LloydsDirect @Period_Start_Month, @CurrentDatePeriod, @PeriodFormat
END
---------------------------------------------------------------------------
-- Determine which version of ULTIMATES the IBNR is to be calculated from 
---------------------------------------------------------------------------


DECLARE @Current_AccidentYear VARCHAR(4)
--DECLARE @Previous_QTR VARCHAR(10)
--DECLARE @Start_Prior_Period VARCHAR(10)

DECLARE @Current_QTR VARCHAR(10)
SET @Current_QTR=REPLACE(@CurrentDatePeriod,'/','0') -- Convert the period to SunPeriod format

SET @Current_AccidentYear=LEFT(@Period,4)

SET NOCOUNT ON

	IF @TableOption='Lloyds Direct Non-Cat' AND @AdhocAllocationFlag=0 
		BEGIN
	PRINT 'Lloyds Direct Non-Cat - ' + @MasterRegion + ' - Allocation Stream'
			-- Keep a copy of the prior version in case of error and the need to manually recall the data
			INSERT INTO IBNR.dbo.Adjustments_Qtr_LloydsDirect_Deleted
				(Delete_Date, Adj_Qtr_ID, SubmitDate, SunPeriod, YearOfAccount, AccidentYear, ActuarialLob, 	
				GrossUltimateUSD,	GrossResUSD, GrossPaidUSD,	AdjGrossIBNR ,	CededUltimateUSD ,	CededResUSD ,CededPaidUSD,	AdjCededIBNR,
				AwwFlag,AdhocAllocationFlag,MasterRegion)
			SELECT 
				GETDATE(),Adj_Qtr_ID, SubmitDate, SunPeriod, YearOfAccount, AccidentYear, ActuarialLob, GrossUltimateUSD,	GrossResUSD, GrossPaidUSD,	AdjGrossIBNR ,	
				CededUltimateUSD ,	CededResUSD, CededPaidUSD,AdjCededIBNR,'N' as AwwFlag,0 AS AdhocAllocationFlag,MasterRegion
			FROM
				IBNR.dbo.Adjustments_Qtr_LloydsDirect 
			WHERE 
				SunPeriod=@PeriodFormat and AwwFlag='N' AND ISNULL(AdhocAllocationFlag,0)=0 AND MasterRegion=@MasterRegion
			
			-- Delete the existing data if it exists before inserting the new calculate data
			DELETE IBNR.dbo.Adjustments_Qtr_LloydsDirect WHERE SunPeriod=@PeriodFormat and AwwFlag='N' AND ISNULL(AdhocAllocationFlag,0)=0 AND MasterRegion=@MasterRegion

		
			-- Calculate and insert the IBNR for accident years prior to the current 
			INSERT INTO IBNR.dbo.Adjustments_Qtr_LloydsDirect
			(
			SubmitDate, 
			SunPeriod, 
			YearOfAccount, 
			AccidentYear, 
			ActuarialLob, 
			GrossUltimateUSD,	
			GrossResUSD,	
			GrossPaidUSD,
			AdjGrossIBNR ,	
			CededUltimateUSD ,	
			CededResUSD ,	
			CededPaidUSD,
			AdjCededIBNR,
			AwwFlag,
			AdhocAllocationFlag,
			MasterRegion
			)
			SELECT
				GETDATE() as Adj_Qtr_SubmitDate, 
				@PeriodFormat as SunPeriod, 
				T1.YearOfAccount as YearOfAccount,
				T1.AccidentYear as Accident_Year, 
				T1.ReserveGroup as ActuarialLob, 
				T1.GrossUltimate as GrossUltiamte,
				ISNULL(SUM(ISNULL(T2.ClaimReserveUSD_FX,0)),0) as GrossResUSD,
				ISNULL(SUM(ISNULL(T2.ClaimPaidUSD,0)),0) as GrossPaidUSD,
				ISNULL(SUM(cast([GrossUltimate] as float)),0) - ISNULL(SUM(ISNULL(T2.ClaimReserveUSD_FX,0)),0) - ISNULL(SUM(ISNULL(T2.ClaimPaidUSD,0)),0)  as AdjGrossIBNR, 
				T1.CededUltimate as CededUltimate,
				ISNULL(SUM(ISNULL(T2.ClaimReserve_RI_USD_FX,0)),0) as CededResUSD,
				ISNULL(SUM(ISNULL(T2.ClaimPaidRIUSD,0)),0) as CededPaidUSD,
				ISNULL(SUM(ISNULL(cast([CededUltimate] as FLOAT),0)),0) + ISNULL(SUM(ISNULL(T2.ClaimReserve_RI_USD_FX,0)),0) + ISNULL(SUM(ISNULL(T2.ClaimPaidRIUSD,0)),0) as AdjCededIBNR,
				'N' as AwwFlag ,
				0 AS AdhocAllocationFlag,
				@MasterRegion AS MasterRegion
			FROM
				IBNR.dbo.stg_ADJ_Non_Cat_LloydsDirect T1 LEFT OUTER JOIN
				(SELECT * FROM IBNR.dbo.IBNR_WorkTable_ITD_Final_LloydsDirect 
				where  ISNULL(CatCode,'-9999')='-9999' AND ISNULL(AwwFlag,'N')='N' AND SunPeriod=@PeriodFormat
				AND ITDPeriod=REPLACE(@CurrentDatePeriod,'/','0')
				AND MasterRegion=@MasterRegion
				) T2 ON 
					t1.reservegroup=t2.ActuarialLOB collate database_default AND
					t1.AccidentYear=T2.AccidentYear AND
					t1.YearOfAccount=T2.YearOfAccount
			WHERE
				T1.ADJPeriod=@Period
				AND T1.AccidentYear<>@Current_AccidentYear
				AND ISNULL(AdhocAllocationFlag,0)=0
				AND T1.MasterRegion=@MasterRegion
			GROUP BY 
				T1.ReserveGroup,
				T1.YearOfAccount,
				T1.AccidentYear,
				T1.GrossUltimate,
				T1.CededUltimate
			order by 
				T1.ReserveGroup,
				T1.AccidentYear


			-- Begining of the current accident year IBNR calcualtion
			-- Get the losses for the current accident year
			SELECT
				ActuarialLOB,
				YearOfAccount,
				SUM(ISNULL(ClaimReserveUSD_FX,0)) as ClaimReserveUSD,
				SUM(ISNULL(ClaimPaidUSD,0)) as ClaimPaidUSD, 
				SUM(ISNULL(ClaimReserve_RI_USD_FX,0)) as ClaimReserveRI_USD,
				SUM(ISNULL(ClaimPaidRIUSD,0)) as ClaimPaidRI_USD
			INTO
				#tmpCurrentQTR_Loss
			FROM	
				IBNR.dbo.IBNR_WorkTable_ITD_Final_LloydsDirect 
			WHERE 
				ISNULL(CatCode,'-9999')='-9999'
				AND AccidentYear=@Current_AccidentYear
				AND ISNULL(AWWFlag,'N')='N'
				AND SunPeriod=@PeriodFormat
				AND ITDPeriod=REPLACE(@CurrentDatePeriod,'/','0')
				AND MasterRegion=@MasterRegion
			GROUP BY 
				ActuarialLOB,
				YearOfAccount
			ORDER BY
				ActuarialLOB,
				YearOfAccount

			-- Get the Accrued Ultimate values  
			SELECT
				COALESCE(T2.ActuarialLob,T1.ActuarialLob) as ActuarialLob,
				PolicyYear as YearOfAccount,
				SUM(Accrued_GrossIBNR) as GrossAccruedUltimate,
				SUM(Accrued_CededIBNR) as CededAccruedUltimate,
				SUM(EarnPremUSD) as EP
			INTO 
				#tmpCurrentQTR_AccruedUltimate
			FROM
				IBNR.dbo.IBNR_WorkTable_Monthly_Final T1 LEFT OUTER JOIN
				IBNR.dbo.MAP_ActuarialLob T2 ON T1.TransactionBranchCode=T2.BranchCode AND T1.Sun_T2_Code=T2.Sun_T2_Code
			WHERE
				SunPeriod=@Current_QTR
				AND AccidentYear=@Current_AccidentYear
				AND ISNULL(AWWFlag,'N')='N'
				AND AllocationSource=@AllocationSource
			GROUP BY
				COALESCE(T2.ActuarialLob,T1.ActuarialLob),
				PolicyYear
				
			-- Get the prior quater changes
			SELECT ActuarialLob, PolicyYear AS YearOfAccount,SUM(ISNULL(GrossIBNRQtrChange,0)) as GrossChange_PreviousQTR,
					SUM(ISNULL(CededIBNRQtrChange,0)) as CededChange_PreviousQTR
			INTO
				#tmpPreviousQTR_Changes

			FROM
			   IBNR.dbo.IBNR_History_Direct_Changes 
			WHERE 	
				AccidentYear=@Current_AccidentYear 
				and SunPeriod<@Current_QTR	  
				and ISNULL(AWWFlag,'N')='N'
				AND CatCode='-9999'
				AND AllocationSource=@AllocationSource
			GROUP BY 
				ActuarialLOB,
				PolicyYear

			INSERT INTO ibnr.dbo.Adjustments_Qtr_LloydsDirect
				(
				SubmitDate, 
				SunPeriod, 
				YearOfAccount, 
				AccidentYear, 
				ActuarialLob, 
				GrossUltimateUSD,	
				GrossResUSD,
				GrossPaidUSD,	
				AdjGrossIBNR ,	
				CededUltimateUSD ,	
				CededResUSD ,
				CededPaidUSD,	
				AdjCededIBNR,
				AwwFlag,
				AdhocAllocationFlag,
				MasterRegion
				)
			SELECT
				GETDATE() as SubmitDate, 
				@PeriodFormat as SunPeriod, 
				T5.YearOfAccount as YearOfAccount,
				T5.[AccidentYear] as AccidentYear, 
				T5.[ReserveGroup] as ActuarialLob, 
				T5.GrossUltimate as GrossUltimate,
				SUM(ISNULL(ClaimReserveUSD,0)) as GrossResUSD,
				SUM(ISNULL(ClaimPaidUSD,0)) as GrossPaidUSD,
				SUM(ISNULL(GrossAccruedUltimate,0)) - SUM(ISNULL(ClaimReserveUSD,0)) - SUM(ISNULL(ClaimPaidUSD,0)) + SUM(ISNULL(GrossChange_PreviousQTR,0)) + SUM(ISNULL(T5.GrossUltimate,0)) as GrossIBNR_Calc,
				T5.CededUltimate as CededUltimate,
				SUM(ISNULL(ClaimReserveRI_USD,0))  as CededResUSD,
				SUM(ISNULL(ClaimPaidRI_USD,0)) as CededPaidUSD,
				(SUM(ISNULL(CededAccruedUltimate,0)) * -1) - (SUM(ISNULL(ClaimReserveRI_USD,0)) * -1) - (SUM(ISNULL(ClaimPaidRI_USD,0)) * -1) + SUM(ISNULL(CededChange_PreviousQTR,0)) + SUM(ISNULL(T5.CededUltimate,0)) as CededIBNR_Calc,
				'N' as AwwFlag,
				0 AS AdhocAllocationFlag,
				@MasterRegion
			FROM
				(SELECT * FROM IBNR.dbo.stg_ADJ_Non_Cat_LloydsDirect 
					WHERE ADJPeriod=@Period AND AccidentYear=@Current_AccidentYear AND ISNULL(AdhocAllocationFlag,0)=0
					AND MasterRegion=@MasterRegion
				) T5 LEFT OUTER JOIN
				#tmpCurrentQTR_AccruedUltimate T1 ON
					T5.ReserveGroup=T1.ActuarialLob collate database_default 
					AND T5.YearOfAccount=T1.YearOfAccount LEFT OUTER JOIN
				#tmpPreviousQTR_Changes T2 ON
					T5.ReserveGroup=T2.ActuarialLob collate database_default 
					AND T5.YearOfAccount=T2.YearOfAccount LEFT OUTER JOIN
				#tmpCurrentQTR_Loss T3 ON
					T5.ReserveGroup=T3.ActuarialLob collate database_default 
					AND T5.YearOfAccount=T3.YearOfAccount 
			GROUP BY
				T5.AccidentYear,
				T5.ReserveGroup,
				T5.YearOfAccount,
				T5.GrossUltimate,
				T5.CededUltimate
			ORDER BY 2,1
		END  -- Lloyds Non Cat

	IF @TableOption='Lloyds Direct Cat' AND @AdhocAllocationFlag=0
		BEGIN
			-- Save the rows about to be deleted by this upload and calculation			
			INSERT INTO IBNR.dbo.Adjustments_Qtr_CAT_LloydsDirect_Deleted
				(Deleted_Date, Adj_Qtr_ID, SubmitDate, SunPeriod, YearOfAccount, AccidentYear, ActuarialLob, InsurerCode, 
				BranchCode, CatCode, GrossUltimateUSD,	GrossResUSD, GrossPaidUSD,	AdjGrossIBNR ,	CededUltimateUSD ,	CededResUSD ,	CededPaidUSD,AdjCededIBNR, AwwFlag,AdhocAllocationFlag)
			SELECT 
				GETDATE(),Adj_Qtr_ID, SubmitDate, SunPeriod, YearOfAccount, AccidentYear, ActuarialLob, InsurerCode, 
				BranchCode, CatCode, GrossUltimateUSD,	GrossResUSD, GrossPaidUSD,	AdjGrossIBNR ,	CededUltimateUSD ,	CededResUSD ,CededPaidUSD,	AdjCededIBNR,'N' as AwwFlag,0 AS AdhocAllocationFlag
			FROM IBNR.dbo.Adjustments_Qtr_CAT_LloydsDirect
			 WHERE SunPeriod=@PeriodFormat
			 AND ISNULL(AdhocAllocationFlag,0)=0

		
			DELETE ibnr.dbo.Adjustments_Qtr_CAT_LloydsDirect WHERE SunPeriod=@PeriodFormat and AwwFlag='N' AND ISNULL(AdhocAllocationFlag,0)=0
				
			-- Calculation of IBNR for all accident years except the current one
			INSERT INTO ibnr.dbo.Adjustments_Qtr_CAT_LloydsDirect
				(
				SubmitDate, 
				SunPeriod, 
				YearOfAccount, 
				AccidentYear, 
				ActuarialLob, 
				InsurerCode, 
				BranchCode, 
				CatCode, 
				GrossUltimateUSD,	
				GrossResUSD,	
				GrossPaidUSD,	
				AdjGrossIBNR ,	
				CededUltimateUSD ,	
				CededResUSD ,	
				CededPaidUSD ,	
				AdjCededIBNR,				
				AwwFlag,
				AdhocAllocationFlag
				)
			SELECT
				GETDATE() as SubmitDate, 
				@PeriodFormat as SunPeriod, 
				T1.YearOfAccount as YearOfAccount,
				T1.AccidentYear as AccidentYear ,
				T1.ReserveGroup as ActuarialLob,
				T1.Carrier as InsurerCode,
				T1.Branch as BranchCode,
				T1.CatCode as CATCODE,
				T1.GrossUltimate,
				ISNULL(SUM(ISNULL(T2.ClaimReserveUSD_FX,0)),0) as GrossResUSD,
				ISNULL(SUM(ISNULL(T2.ClaimPaidUSD,0)),0) as GrossPaidUSD,	
				ISNULL(SUM(cast([GrossUltimate] as float)),0) - ISNULL(SUM(ISNULL(T2.ClaimReserveUSD_FX,0)),0) - ISNULL(SUM(ISNULL(T2.ClaimPaidUSD,0)),0)  as GrossIBNR,
				T1.CededUltimate,
				ISNULL(SUM(ISNULL(T2.ClaimReserve_RI_USD_FX,0)),0) as CededResUSD,
				ISNULL(SUM(ISNULL(T2.ClaimPaidRIUSD,0)),0) as CededPaidUSD,	
				ISNULL(SUM(ISNULL(cast([CededUltimate] as FLOAT),0)),0) + ISNULL(SUM(ISNULL(T2.ClaimReserve_RI_USD_FX,0)),0) + ISNULL(SUM(ISNULL(T2.ClaimPaidRIUSD,0)),0) as CededIBNR,
				'N' as AwwFlag,
				0 AS AdhocAllocationFlag
			FROM
				(SELECT * FROM IBNR.dbo.stg_ADJ_Cat_LloydsDirect WHERE ADJPeriod=@Period and AccidentYear<>@Current_AccidentYear AND ISNULL(AdhocAllocationFlag,0)=0) T1 LEFT OUTER JOIN
				(SELECT ActuarialLob, YearOfAccount,AccidentYear, InsurerCode, BranchCode,CATCODE, SUM(ClaimReserveUSD_FX) as ClaimReserveUSD_FX,
					SUM(ClaimPaidUSD) as ClaimPaidUSD,	SUM(ClaimReserve_RI_USD_FX) as ClaimReserve_RI_USD_FX, SUM(ClaimPaidRIUSD) as ClaimPaidRIUSD
					FROM IBNR.dbo.IBNR_Worktable_ITD_Final_CAT_LloydsDirect WHERE ISNULL(AWWFlag,'N')='N' AND SunPeriod=@PeriodFormat AND ITDPeriod=REPLACE(@CurrentDatePeriod,'/','0')
					GROUP BY ActuarialLob, YearOfAccount,AccidentYear, InsurerCode, BranchCode,CATCODE) T2 ON 
				t1.ReserveGroup=t2.ActuarialLOB collate database_default AND
				t1.YearOfAccount=T2.YearOfAccount AND
				t1.AccidentYear=T2.AccidentYear AND
				t1.Carrier=T2.InsurerCode collate database_default AND
				t1.Branch=T2.BranchCode collate database_default AND
				t1.CatCode=T2.CatCode collate database_default
			GROUP BY 
				T1.YearOfAccount,
				T1.AccidentYear,
				T1.ReserveGroup,
				T1.Carrier,
				T1.Branch,
				T1.CatCode,
				T1.GrossUltimate,
				T1.CededUltimate
			order by 
				T1.ReserveGroup,
				T1.YearOfAccount,
				T1.AccidentYear,
				T1.Carrier,
				T1.Branch,
				T1.CatCode

			-- Calculation of IBNR for the current accident year
			-- Get the ITD losses for current accident year calc
		SELECT
			ActuarialLOB,
			YearOfAccount,
			InsurerCode,
			BranchCode,
			CatCode,
			SUM(ISNULL(ClaimReserveUSD_FX,0)) as ClaimReserveUSD,
			SUM(ISNULL(ClaimPaidUSD,0)) as ClaimPaidUSD, 
			SUM(ISNULL(ClaimReserve_RI_USD_FX,0)) as ClaimReserveRI_USD,
			SUM(ISNULL(ClaimPaidRIUSD,0)) as ClaimPaidRI_USD
		INTO
			#tmpCurrentQTR_Loss_INT_CAT
		FROM	
			IBNR.dbo.IBNR_Worktable_ITD_Final_CAT_LloydsDirect
		WHERE 
			SunPeriod=@Current_QTR
			AND AccidentYear=@Current_AccidentYear
			AND ISNULL(AwwFlag,'N')='N'
			AND CatCode<>'-9999'
			AND ITDPeriod=REPLACE(@CurrentDatePeriod,'/','0')
			AND MasterRegion=@MasterRegion
		GROUP BY 
			ActuarialLOB,
			YearOfAccount,
			InsurerCode,
			BranchCode,
			CATCODE
		ORDER BY
			ActuarialLOB,
			InsurerCode,
			BranchCode,
			CatCode

		-- Get the prior changes for the current accident year
		SELECT
			ActuarialLob,
			PolicyYear AS YearOfAccount,
			TransactionInsurerCode,
			TransactionBranchCode,
			CatCode,
			SUM(ISNULL(GrossIBNRQtrChange,0)) as GrossChange_PreviousQTR,
			SUM(ISNULL(CededIBNRQtrChange,0)) as CededChange_PreviousQTR
		INTO
			#tmpPreviousQTR_Changes_LloydsDirect_CAT
		FROM
			IBNR.dbo.IBNR_History_Direct_Changes
		WHERE
			AccidentYear=@Current_AccidentYear AND SunPeriod<@Current_QTR
			AND AllocationSource='Lloyds Cat'	
				---AND ISNULL(AwwFlag,'N')='N'
				---AND CatCode<>'-9999'
		GROUP BY
			ActuarialLob,
			PolicyYear ,
			TransactionInsurerCode,
			TransactionBranchCode,
			CATCODE

		INSERT INTO ibnr.dbo.Adjustments_Qtr_CAT_LloydsDirect
			(
			SubmitDate, 
			SunPeriod, 
			YearOfAccount, 
			AccidentYear, 
			ActuarialLob, 
			InsurerCode, 
			BranchCode, 
			CatCode, 
			GrossUltimateUSD,	
			GrossResUSD,
			GrossPaidUSD,	
			AdjGrossIBNR ,	
			CededUltimateUSD ,	
			CededResUSD ,	
			CededPaidUSD ,	
			AdjCededIBNR,				
			AwwFlag,
			AdhocAllocationFlag
			)
		SELECT
			GETDATE() as SubmitDate, 
			@PeriodFormat as SunPeriod, 
			T5.YearOfAccount as YearOfAccount, 
			T5.AccidentYear as AccidentYear, 
			T5.ReserveGroup as ActuarialLob, 
			T5.Carrier as InsurerCode, 
			T5.Branch as BranchCode, 
			T5.CatCode as CatCode, 
			T5.GrossUltimate,
			SUM(ISNULL(ClaimReserveUSD,0)) as GrossResUSD,
			SUM(ISNULL(ClaimPaidUSD,0))  as GrossPaidUSD, 
			-SUM(ISNULL(ClaimReserveUSD,0)) - SUM(ISNULL(ClaimPaidUSD,0)) + SUM(ISNULL(GrossChange_PreviousQTR,0)) + SUM(ISNULL(T5.GrossUltimate,0)) as GrossIBNR_Calc, 
			T5.CededUltimate,
			SUM(ISNULL(ClaimReserveRI_USD,0)) as CededResUSD,
			SUM(ISNULL(ClaimPaidRI_USD,0))  as CededPaidUSD,
			-(SUM(ISNULL(ClaimReserveRI_USD,0)) * -1) - (SUM(ISNULL(ClaimPaidRI_USD,0)) * -1) + SUM(ISNULL(CededChange_PreviousQTR,0)) + SUM(ISNULL(T5.CededUltimate,0)) as CededIBNR_Calc,
			'N' as AwwFlag,
			0 AS AdhocAllocationFlag
		FROM
			(SELECT * FROM IBNR.dbo.stg_ADJ_Cat_LloydsDirect 
				WHERE ADJPeriod=@Period and AccidentYear=@Current_AccidentYear 
				AND ISNULL(AdhocAllocationFlag,0)=0 
			)T5 LEFT OUTER JOIN
			#tmpCurrentQTR_Loss_INT_CAT T2 ON
				T5.YearOfAccount=T2.YearOfAccount AND
				T5.ReserveGroup=T2.ActuarialLob collate database_default AND
				T5.Carrier=T2.InsurerCode collate database_default AND
				T5.Branch=T2.BranchCode collate database_default AND
				T5.CATCODE=T2.CATCODE collate database_default LEFT OUTER JOIN
			#tmpPreviousQTR_Changes_LloydsDirect_CAT T1 ON
				T5.YearOfAccount=T1.YearOfAccount AND
				T5.ReserveGroup=T1.ActuarialLob collate database_default AND
				T5.Carrier=T1.TransactionInsurerCode collate database_default AND
				T5.Branch=T1.TransactionBranchCode collate database_default AND
				T5.CATCODE=T1.CATCODE collate database_default 
		GROUP BY
			T5.YearOfAccount,
			T5.AccidentYear, 
			T5.ReserveGroup, 
			T5.Carrier,
			T5.Branch,
			T5.CatCode,
			T5.GrossUltimate,
			T5.CededUltimate
		
		END  -- @TableOption='US Cat' AND @MasterRegion='USA'

	IF @TableOption='Lloyds Direct Non-Cat AWW' AND @AdhocAllocationFlag=0
		BEGIN
			-- Keep a copy of the prior version in case of error and the need to manually recall the data
			INSERT INTO IBNR.dbo.Adjustments_Qtr_LloydsDirect_Deleted
				(Delete_Date, Adj_Qtr_ID, SubmitDate, SunPeriod, YearOfAccount, AccidentYear, ActuarialLob, AdjGrossIBNR, AdjCededIBNR, AwwFlag)
			SELECT 
				GETDATE(),Adj_Qtr_ID, SubmitDate, SunPeriod, YearOfAccount, AccidentYear, ActuarialLob, AdjGrossIBNR, AdjCededIBNR, 'Y' as AwwFlag
			FROM
				IBNR.dbo.Adjustments_Qtr_LloydsDirect WHERE SunPeriod=@PeriodFormat and AwwFlag='Y'
			
			-- Delete the existing data if it exists before inserting the new calculate data
			DELETE IBNR.dbo.Adjustments_Qtr_LloydsDirect WHERE SunPeriod=@PeriodFormat and AwwFlag='Y'

		
			-- Calculate and insert the IBNR for accident years prior to the current 
			INSERT INTO IBNR.dbo.Adjustments_Qtr_LloydsDirect
			(
			SubmitDate, 
			SunPeriod, 
			YearOfAccount, 
			AccidentYear, 
			ActuarialLob, 
			AdjGrossIBNR, 
			AdjCededIBNR,
			AwwFlag
			)
			SELECT
				GETDATE() as Adj_Qtr_SubmitDate, 
				@PeriodFormat as SunPeriod, 
				T1.YearOfAccount as YearOfAccount,
				T1.[AccidentYear] as Accident_Year, 
				T1.[ReserveGroup] as ActuarialLob, 
				ISNULL(SUM(cast([GrossUltimate] as float)),0) - ISNULL(SUM(ISNULL(T2.ClaimReserveUSD,0)),0) - ISNULL(SUM(ISNULL(T2.ClaimPaidUSD,0)),0) + (ISNULL(SUM(ISNULL(T2.ClaimReserveUSD,0)),0) - ISNULL(SUM(ISNULL(T2.ClaimReserveUSD,0)),0)) as AdjGrossIBNR, 
				ISNULL(SUM(ISNULL(cast([CededUltimate] as FLOAT),0)),0) + ISNULL(SUM(ISNULL(T2.ClaimReserve_RI_USD,0)),0) + ISNULL(SUM(ISNULL(T2.ClaimPaidRIUSD,0)),0) as AdjCededIBNR,
				'Y' as AwwFlag
			FROM
				IBNR.dbo.stg_ADJ_Non_Cat_LloydsDirect T1 LEFT OUTER JOIN
				(SELECT * FROM IBNR.dbo.IBNR_WorkTable_ITD_Final_LloydsDirect where  ISNULL(CatCode,'-9999')='-9999') T2 ON 
					t1.[reservegroup]=t2.ActuarialLOB collate database_default AND
					t1.[AccidentYear]=T2.AccidentYear 
			WHERE
				T1.ADJPeriod=@Period
				AND T1.AccidentYear<>@Current_AccidentYear
			GROUP BY 
				T1.ReserveGroup,
				T1.YearOfAccount,
				T1.AccidentYear
			order by 
				T1.ReserveGroup,
				T1.AccidentYear


			-- Begining of the current accident year IBNR calcualtion
			-- Get the losses for the current accident year
			SELECT
				ActuarialLOB,
				YearOfAccount,
				SUM(ISNULL(ClaimReserveUSD,0)) as ClaimReserveUSD,
				SUM(ISNULL(ClaimPaidUSD,0)) as ClaimPaidUSD, 
				SUM(ISNULL(ClaimReserve_RI_USD,0)) as ClaimReserveRI_USD,
				SUM(ISNULL(ClaimPaidRIUSD,0)) as ClaimPaidRI_USD
			INTO
				#tmpCurrentQTR_LossAWW
			FROM	
				IBNR.dbo.IBNR_WorkTable_ITD_Final_LloydsDirect 
			WHERE 
				ISNULL(CatCode,'-9999')='-9999'
				AND AccidentYear=@Current_AccidentYear
				AND ISNULL(AWWFlag,'N')='Y'
			GROUP BY 
				ActuarialLOB,
				YearOfAccount
			ORDER BY
				ActuarialLOB,
				YearOfAccount

			-- Get the Accrued Ultimate values  
			SELECT
				ActuarialLob,
				PolicyYear as YearOfAccount,
				SUM(Accrued_GrossIBNR) as GrossAccruedUltimate,
				SUM(Accrued_CededIBNR) as CededAccruedUltimate,
				SUM(EarnPremUSD) as EP
			INTO 
				#tmpCurrentQTR_AccruedUltimateAWW
			FROM
				IBNR.dbo.IBNR_WorkTable_Monthly_Final
			WHERE
				SunPeriod=@Current_QTR
				AND AccidentYear=@Current_AccidentYear
				AND ISNULL(AWWFlag,'N')='Y'
			GROUP BY
				ActuarialLOB,
				PolicyYear
				
			-- Get the prior quater changes
			SELECT
				COALESCE(T1.ActuarialLob,T2.ActuarialLob) as ActuarialLob,
				COALESCE(T1.YearOfAccount, T2.YearOfAccount) as YearOfAccount,
				ISNULL(SUM(GrossChange_PreviousQTR),0) as GrossChange_PreviousQTR,
				ISNULL(SUM(CededChange_PreviousQTR),0) as CededChange_PreviousQTR
			INTO
				#tmpPreviousQTR_ChangesAWW
			FROM
				(SELECT ActuarialLob, PolicyYear as YearOfAccount,SUM(ISNULL(GrossIBNR_Qtr_Change,0)) as GrossChange_PreviousQTR FROM
					   IBNR.dbo.IBNR_History_Gross_Changes 
				 WHERE 	
					AccidentYear=@Current_AccidentYear 
					and SunPeriod<@Current_QTR	  
					and ISNULL(AWWFlag,'N')='Y'
				 GROUP BY 
					ActuarialLOB,
					PolicyYear
				)  T1    FULL OUTER JOIN
				(SELECT ActuarialLob, PolicyYear as YearOfAccount,
					SUM(ISNULL(CededIBNR_Qtr_Change,0)) as CededChange_PreviousQTR FROM
					   IBNR.dbo.IBNR_History_Ceded_Changes 
				 WHERE 	
					AccidentYear=@Current_AccidentYear 
					and SunPeriod<@Current_QTR	   
					and ISNULL(AWWFlag,'N')='Y'
				 GROUP BY ActuarialLOB, PolicyYear
				)  T2   ON
					T1.ActuarialLob=T2.ActuarialLob
					AND T1.YearOfAccount=T2.YearOfAccount 
			GROUP BY
				COALESCE(T1.ActuarialLob,T2.ActuarialLob),
				COALESCE(T1.YearOfAccount, T2.YearOfAccount)

			INSERT INTO ibnr.dbo.Adjustments_Qtr_LloydsDirect
				(
				SubmitDate, 
				SunPeriod, 
				YearOfAccount, 
				AccidentYear, 
				ActuarialLob, 
				AdjGrossIBNR, 
				AdjCededIBNR,
				AwwFlag
				)
			SELECT
				GETDATE() as Adj_Qtr_SubmitDate, 
				@PeriodFormat as Adj_Qtr_Period, 
				T5.YearOfAccount as YearOfAccount,
				T5.AccidentYear as AccidentYear, 
				T5.ReserveGroup as ActuarialLob, 
				SUM(ISNULL(GrossAccruedUltimate,0)) - SUM(ISNULL(ClaimReserveUSD,0)) - SUM(ISNULL(ClaimPaidUSD,0)) + SUM(ISNULL(GrossChange_PreviousQTR,0)) + SUM(ISNULL(T5.GrossUltimate,0)) as GrossIBNR_Calc,
				(SUM(ISNULL(CededAccruedUltimate,0)) * -1) - (SUM(ISNULL(ClaimReserveRI_USD,0)) * -1) - (SUM(ISNULL(ClaimPaidRI_USD,0)) * -1) + SUM(ISNULL(CededChange_PreviousQTR,0)) + SUM(ISNULL(T5.CededUltimate,0)) as CededIBNR_Calc,
				'Y' as AwwFlag
			FROM
				(SELECT * FROM IBNR.dbo.stg_ADJ_Non_Cat_LloydsDirect WHERE ADJPeriod=@Period AND AccidentYear=@Current_AccidentYear) T5 LEFT OUTER JOIN
				#tmpCurrentQTR_AccruedUltimateAWW T1 ON
					T5.ReserveGroup=T1.ActuarialLob collate database_default 
					AND T5.YearOfAccount=T1.YearOfAccount LEFT OUTER JOIN
				#tmpPreviousQTR_ChangesAWW T2 ON
					T5.ReserveGroup=T2.ActuarialLob collate database_default LEFT OUTER JOIN
				#tmpCurrentQTR_LossAWW T3 ON
					T5.ReserveGroup=T3.ActuarialLob collate database_default 
			GROUP BY
				T5.AccidentYear,
				T5.ReserveGroup,
				T5.YearOfAccount
			ORDER BY
				T5.ReserveGroup,
				T5.YearOfAccount,
				T5.AccidentYear

		END  -- Lloyds Non Cat AWW



	IF @TableOption='Lloyds Direct Non-Cat' AND @AdhocAllocationFlag=1
		BEGIN
			-- Keep a copy of the prior version in case of error and the need to manually recall the data
			INSERT INTO IBNR.dbo.Adjustments_Qtr_LloydsDirect_Deleted
				(Delete_Date, Adj_Qtr_ID, SubmitDate, SunPeriod, YearOfAccount, AccidentYear, ActuarialLob, 	
				GrossUltimateUSD,	GrossResUSD, GrossPaidUSD,	AdjGrossIBNR ,	CededUltimateUSD ,	CededResUSD ,CededPaidUSD,	AdjCededIBNR,
				AwwFlag,AdhocAllocationFlag)
			SELECT 
				GETDATE(),Adj_Qtr_ID, SubmitDate, SunPeriod, YearOfAccount, AccidentYear, ActuarialLob, GrossUltimateUSD,	GrossResUSD, GrossPaidUSD,	AdjGrossIBNR ,	
				CededUltimateUSD ,	CededResUSD, CededPaidUSD,AdjCededIBNR,'N' as AwwFlag,1 AS AdhocAllocationFlag
			FROM
				IBNR.dbo.Adjustments_Qtr_LloydsDirect WHERE SunPeriod=@PeriodFormat and AwwFlag='N' AND ISNULL(AdhocAllocationFlag,0)=1
			
			-- Delete the existing data if it exists before inserting the new calculate data
			DELETE IBNR.dbo.Adjustments_Qtr_LloydsDirect WHERE SunPeriod=@PeriodFormat and AwwFlag='N' AND AdhocAllocationFlag=1

		
			-- Calculate and insert the IBNR for accident years prior to the current 
			INSERT INTO IBNR.dbo.Adjustments_Qtr_LloydsDirect
			(
			SubmitDate, 
			SunPeriod, 
			YearOfAccount, 
			AccidentYear, 
			ActuarialLob, 
			GrossUltimateUSD,	
			GrossResUSD,	
			GrossPaidUSD,
			AdjGrossIBNR ,	
			CededUltimateUSD ,	
			CededResUSD ,	
			CededPaidUSD,
			AdjCededIBNR,
			AwwFlag,
			AdhocAllocationFlag,
			MasterRegion
			)
			SELECT
				GETDATE() as Adj_Qtr_SubmitDate, 
				@PeriodFormat as SunPeriod, 
				YearOfAccount as YearOfAccount,
				AccidentYear as Accident_Year, 
				ReserveGroup as ActuarialLob, 
				GrossUltimate as GrossUltiamte,
				0 as GrossResUSD,
				0 as GrossPaidUSD,
				ISNULL(SUM(cast([GrossUltimate] as float)),0)  as AdjGrossIBNR, 
				CededUltimate as CededUltimate,
				0 as CededResUSD,
				0 as CededPaidUSD,
				ISNULL(SUM(ISNULL(cast([CededUltimate] as FLOAT),0)),0)  as AdjCededIBNR,
				'N' as AwwFlag ,
				1 AS AdhocAllocationFlag,
				MasterRegion
			FROM
				IBNR.dbo.stg_ADJ_Non_Cat_LloydsDirect T1 
			WHERE
				T1.ADJPeriod=@Period
				AND ISNULL(AdhocAllocationFlag,0)=1
			GROUP BY 
				ReserveGroup,
				YearOfAccount,
				AccidentYear,
				GrossUltimate,
				CededUltimate,
				MasterRegion
			order by 
				ReserveGroup,
				AccidentYear
		END


	IF @TableOption='Lloyds Direct Cat' AND @AdhocAllocationFlag=1
		BEGIN
			INSERT INTO IBNR.dbo.Adjustments_Qtr_CAT_LloydsDirect_Deleted
				(Deleted_Date, Adj_Qtr_ID, SubmitDate, SunPeriod, YearOfAccount, AccidentYear, ActuarialLob, InsurerCode, 
				BranchCode, CatCode, GrossUltimateUSD,	GrossResUSD, GrossPaidUSD,	AdjGrossIBNR ,	CededUltimateUSD ,	CededResUSD ,	CededPaidUSD,AdjCededIBNR, AwwFlag,AdhocAllocationFlag)
			SELECT 
				GETDATE(),Adj_Qtr_ID, SubmitDate, SunPeriod, YearOfAccount, AccidentYear, ActuarialLob, InsurerCode, 
				BranchCode, CatCode, GrossUltimateUSD,	GrossResUSD, GrossPaidUSD,	AdjGrossIBNR ,	CededUltimateUSD ,	CededResUSD ,CededPaidUSD,	AdjCededIBNR,'N' as AwwFlag,1 AS AdhocAllocationFlag
			FROM IBNR.dbo.Adjustments_Qtr_CAT_LloydsDirect
			 WHERE SunPeriod=@PeriodFormat
			 AND ISNULL(AdhocAllocationFlag,0)=1

		
			DELETE ibnr.dbo.Adjustments_Qtr_CAT_LloydsDirect WHERE SunPeriod=@PeriodFormat and AwwFlag='N' AND ISNULL(AdhocAllocationFlag,0)=1
				
			-- Calculation of IBNR for all accident years except the current one
			INSERT INTO ibnr.dbo.Adjustments_Qtr_CAT_LloydsDirect
				(
				SubmitDate, 
				SunPeriod, 
				YearOfAccount, 
				AccidentYear, 
				ActuarialLob, 
				InsurerCode, 
				BranchCode, 
				CatCode, 
				GrossUltimateUSD,	
				GrossResUSD,	
				GrossPaidUSD,	
				AdjGrossIBNR ,	
				CededUltimateUSD ,	
				CededResUSD ,	
				CededPaidUSD ,	
				AdjCededIBNR,				
				AwwFlag,
				AdhocAllocationFlag
				)
			SELECT
				GETDATE() as SubmitDate, 
				@PeriodFormat as SunPeriod, 
				YearOfAccount as YearOfAccount,
				AccidentYear as AccidentYear ,
				ReserveGroup as ActuarialLob,
				Carrier as InsurerCode,
				Branch as BranchCode,
				CatCode as CATCODE,
				GrossUltimate,
				0 as GrossResUSD,
				0 as GrossPaidUSD,	
				ISNULL(SUM(cast([GrossUltimate] as float)),0)   as GrossIBNR,
				CededUltimate,
				0 as CededResUSD,
				0 as CededPaidUSD,	
				ISNULL(SUM(ISNULL(cast([CededUltimate] as FLOAT),0)),0) as CededIBNR,
				'N' as AwwFlag,
				1 AS AdhocAllocationFlag
			FROM
				IBNR.dbo.stg_ADJ_Cat_LloydsDirect 
			WHERE 
				ADJPeriod=@Period
				AND ISNULL(AdhocAllocationFlag,0)=1
			GROUP BY 
				YearOfAccount,
				AccidentYear,
				ReserveGroup,
				Carrier,
				Branch,
				CatCode,
				GrossUltimate,
				CededUltimate
			order by 
				ReserveGroup,
				YearOfAccount,
				AccidentYear,
				Carrier,
				Branch,
				CatCode

		END


	SET NOCOUNT OFF
END


