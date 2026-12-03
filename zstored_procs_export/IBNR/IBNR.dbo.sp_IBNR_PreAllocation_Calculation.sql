-- Database: IBNR
-- Schema: dbo
-- Procedure: sp_IBNR_PreAllocation_Calculation


-- exec dbo.sp_IBNR_PreAllocation_Calculation '2022/06','EuroRegion','EuroRegion',1
CREATE PROC dbo.sp_IBNR_PreAllocation_Calculation
	@Period VARCHAR(7), -- Expects format of 'YYYY/MM' as input
	@PolicySource VARCHAR(25), -- Expects DRAGON, GENIUS, OPENBOX
	@TableOption VARCHAR(50),
	@AdhocAllocationFlag SMALLINT =0 -- US CAT, US Non CAT etc
AS 

	/*****************************************************************************
	**		Name:	dbo.sp_IBNR_PreAllocation_Calculation
	**		Desc:	Using Incurred ITD amounts and submitted ultimate values from users
					calculate the starting balance IBNR that is to be allocated
	**		Tables:  
	**			dbo.Adjustments_QTR
	**			dbo.Adjustments_QTR_INT_CAT
	**			dbo.Adjustments_QTR_US_CAT

	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		12/05/2011	Gray Eastaugh	Initial verstion
	**		09/05/2013	Gray Eastaugh	AWW Update to exclude AWW for regular IBNR stream
	**		03/22/2014	Gray Eastaugh	Update to correct a bug with certain AWW double counts of ultimate
	**		11/10/2014	Gray Eastaugh	Update for adhoc-allocation option
			12/09/2014	Gray Eastaugh	Update to use combined History changes table
			05/20/2015	Gray Eastaugh	Update for US Cat to include Bermuda cat structure
			06/06/2015	Gray Eastaugh	Update to include allocation source in ITD loss tables for starting balance IBNR calculations
			2017-02-24	Gray Eastaugh	Update to include logic for Lloyds Bermuda in US Non-Cat stream
			2017-10-19	Gray Eastaugh	Update to include logic for FirstGen
			2017-11-05	Gray Eastaugh	Update to remove FX negation logic for US processes
			2018-02-08	Gray Eastaugh	Update to include cededpolicynumber for targeted US Cat allocations
			2018-02-14	Gray Eastaugh	Update to include double sided check for losses not included in the upload submission in the calcualtion of starting IBNR
			2018-03-12  Gray Eastaugh	Addition of AsiaPac (FirstGen so far) and Euro (Websure) source
			2018-09-14	Gray Eastaugh	Fix to current AY logic on US Cat to join on cededpolicynumber when null or uncoded
			2018-12-11	Gray Eastaugh	Update to include cededpolicynumber for targeted US Cat allocations (Genius Bermuda)
			2019-10-16	Gray Eastaugh	AsiaPac updates to support USD reporting currency for Labuan Preium
			2020-05-25	Gray Eastaugh	Update to merge Genius/Premium for AsiaPac Labuan
			2020-06-08	Gray Eastaugh	Update to change the Qtr calc to reflect no actuarial closes in Q1 and Q3
	******************************************************************************/

    SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
	
BEGIN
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

IF @AdhocAllocationFlag=0 
BEGIN
	  EXEC IBNR.dbo.sp_IBNR_ITD_Incurred_Build @CurrentDatePeriod
END

-- Initial Setup of Table for QTR Loss/CatLoss
-- should be run at the same time as the IBNR calc so that the claim incurreds are in synch
DECLARE @Period_Start_Month VARCHAR(10)
/* -- removed June 8th,2020 to reflect no QTR close fo actuarial in Q1 and Q3 so the prior period logic needs to be ammended
SELECT @Period_Start_Month=CASE	
							WHEN RIGHT(@CurrentDatePeriod,2) IN ('01','02','03') THEN LEFT(@CurrentDatePeriod,5) + '01'
							WHEN RIGHT(@CurrentDatePeriod,2) IN ('04','05','06') THEN LEFT(@CurrentDatePeriod,5) + '04'
							WHEN RIGHT(@CurrentDatePeriod,2) IN ('07','08','09') THEN LEFT(@CurrentDatePeriod,5) + '07'
							WHEN RIGHT(@CurrentDatePeriod,2) IN ('10','11','12') THEN LEFT(@CurrentDatePeriod,5) + '10'
							END 
*/

SELECT @Period_Start_Month=CASE	
							WHEN RIGHT(@CurrentDatePeriod,2) IN ('01','02','03','04','05','06') THEN LEFT(@CurrentDatePeriod,5) + '01'
							WHEN RIGHT(@CurrentDatePeriod,2) IN ('07','08','09','10','11','12') THEN LEFT(@CurrentDatePeriod,5) + '07'
							END 



DECLARE @PeriodFormat VARCHAR(7)
SET @PeriodFormat=REPLACE(@Period,'/','0')

IF @AdhocAllocationFlag=0
BEGIN
	EXEC IBNR.dbo.spCreate_QTR_Loss_Summary_OC @Period_Start_Month, @CurrentDatePeriod, @PeriodFormat
END

---------------------------------------------------------------------------
-- Determine which version of ULTIMATES the IBNR is to be calculated from 
---------------------------------------------------------------------------

DECLARE @AllocationSource VARCHAR(10)
DECLARE @Current_AccidentYear VARCHAR(4)


DECLARE @Current_QTR VARCHAR(10)
SET @Current_QTR=REPLACE(@CurrentDatePeriod,'/','0') -- Convert the period to SunPeriod format

SET @Current_AccidentYear=LEFT(@Period,4)

SET NOCOUNT ON

SELECT @AllocationSource=CASE 
							WHEN @TableOption='US Non-Cat' AND @PolicySource in ('DRAGON') THEN 'Dragon' 
							WHEN @TableOption='US Non-Cat' AND @PolicySource in ('GENIUS') THEN 'Genius US'
							WHEN @TableOption='US Cat' THEN 'US Cat' 
							WHEN @TableOption='International Non-Cat' THEN 'Genius INT'
							WHEN @TableOption='International Cat' THEN 'INT Cat'
							WHEN @tableOption='AsiaPac' THEN 'AsiaPac'
							WHEN @TableOption='EuroRegion' THEN 'EuroRegion'
						  END	 

PRINT 'Allocation Source is determined as: '  + @AllocationSource

	IF @TableOption='EuroRegion'  AND @AdhocAllocationFlag=0
	BEGIN
	-- EURO REGION
			INSERT INTO IBNR.dbo.Adjustments_Qtr_Deleted
				(Deleted_Date,Adj_Qtr_ID, Adj_Qtr_SubmitDate, Adj_Qtr_Period, Adj_Qtr_Accident_Year, Adj_Qtr_Reserve_Group, Adj_Qtr_Branch_Code, Adj_Qtr_Gross_IBNR, Adj_Qtr_Ceded_IBNR, Adj_Qtr_Mapping_Key, PolicySource, Region,AdhocAllocationFlag)
			SELECT 
				GETDATE(),Adj_Qtr_ID, Adj_Qtr_SubmitDate, Adj_Qtr_Period, Adj_Qtr_Accident_Year, Adj_Qtr_Reserve_Group, Adj_Qtr_Branch_Code, Adj_Qtr_Gross_IBNR, Adj_Qtr_Ceded_IBNR, Adj_Qtr_Mapping_Key, PolicySource, Region,AdhocAllocationFlag
			FROM
				IBNR.dbo.Adjustments_Qtr WHERE Adj_Qtr_Period=@Period and Region='Euro' and ISNULL(AdhocAllocationFlag,0)=0
		
			DELETE ibnr.dbo.Adjustments_Qtr WHERE Adj_Qtr_Period=@Period and Region='Euro' AND isnull(AdhocAllocationFlag,0)=0

		INSERT INTO ibnr.dbo.Adjustments_Qtr
			(
			Adj_Qtr_SubmitDate, 
			Adj_Qtr_Period, 
			Adj_Qtr_Accident_Year, 
			Adj_Qtr_Reserve_Group, 
			Adj_Qtr_Branch_Code, 
			Adj_Qtr_Gross_IBNR, 
			Adj_Qtr_Ceded_IBNR, 
			Adj_Qtr_Mapping_Key, 
			PolicySource, 
			Region	,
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
			T1.[ReserveGroup] Adj_Qtr_Reserve_Group, 
			NULL as Adj_Qtr_Branch_Code, 
			ISNULL(SUM(cast([GrossUltimate] as float)),0) - ISNULL(SUM(ISNULL(T2.ClaimReserveUSD_FX,0)),0) - ISNULL(SUM(ISNULL(T2.ClaimPaidUSD,0)),0)  as Adj_Qtr_Gross_IBNR, 
			ISNULL(SUM(ISNULL(cast([CededUltimate] as FLOAT),0)),0) + ISNULL(SUM(ISNULL(T2.ClaimReserve_RI_USD_FX,0)),0) + ISNULL(SUM(ISNULL(T2.ClaimPaidRIUSD,0)),0) as Adj_Qtr_Ceded_IBNR, 
			NULL as Adj_Qtr_Mapping_Key, 
			'Multiple' as PolicySource, 
			'Euro' as Region	,
			0 as AdhocAllocationFlag,
			ISNULL(SUM(ISNULL(T2.ClaimReserveUSD_FX,0)),0) AS GrossResUSDFX,
			ISNULL(SUM(ISNULL(T2.ClaimPaidUSD,0)),0) GrossPaidUSD,
			ISNULL(SUM(ISNULL(T2.ClaimReserve_RI_USD_FX,0)),0) CededResUSDFX,
			ISNULL(SUM(ISNULL(T2.ClaimPaidRIUSD,0)),0) CededPaidUSD,
			SUM(ISNULL(T1.GrossUltimate,0)) AS GrossUltimate,
			SUM(ISNULL(T1.CededUltimate,0)) AS CededUltimate
		FROM 
			IBNR.dbo.stg_ADJ_EuroRegion_Non_Cat T1
			LEFT OUTER JOIN
				(	SELECT 
						SunPeriod, ActuarialLOB, AccidentYear,
						SUM(ClaimPaidUSD) as ClaimPaidUSD,
						SUM(ClaimPaidRIUSD) as ClaimPaidRIUSD, 
						SUM(ClaimReserveUSD) as ClaimReserveUSD, 
						SUM(ClaimReserveUSD_FX) as ClaimReserveUSD_FX, 
						SUM(ClaimReserve_RI_USD) as ClaimReserve_RI_USD, 
						SUM(ClaimReserve_RI_USD_FX) as ClaimReserve_RI_USD_FX
					FROM 
						IBNR.dbo.IBNR_WorkTable_ITD_Final where AllocationSource=@AllocationSource  AND SunPeriod=@Current_QTR
					GROUP BY
						SunPeriod, ActuarialLOB, AccidentYear	
				) T2 ON 
				t1.[reservegroup]=t2.ActuarialLOB collate database_default AND
				t1.[AccidentYear]=T2.AccidentYear 
		WHERE 
			T1.ADJPeriod=@Period 
			AND T1.AccidentYear<>@Current_AccidentYear
			AND ISNULL(T1.AdhocAllocationFlag,0)=0
		GROUP BY 
			T1.[ReserveGroup],
			T1.[AccidentYear]
		order by 
			T1.[ReserveGroup],
			T1.[AccidentYear]


		-- Current Accident Year calcualtion
		-- Euro Region
		SELECT
			ActuarialLOB,
			SUM(ISNULL(ClaimReserveUSD_FX,0)) as ClaimReserveUSD,
			SUM(ISNULL(ClaimPaidUSD,0)) as ClaimPaidUSD, 
			SUM(ISNULL(ClaimReserve_RI_USD_FX,0)) as ClaimReserveRI_USD,
			SUM(ISNULL(ClaimPaidRIUSD,0)) as ClaimPaidRI_USD
		INTO
			#tmpCurrentQTR_Loss_Euro
		FROM	
			IBNR.dbo.IBNR_WorkTable_ITD_Final 
		WHERE 
			AllocationSource=@AllocationSource
			AND SunPeriod=@Current_QTR
			AND AccidentYear=@Current_AccidentYear
		GROUP BY 
			ActuarialLOB
		ORDER BY
			ActuarialLOB


		-- Get the Accrued Ultimate values  
		SELECT
			COALESCE(T2.ActuarialLob,T1.ActuarialLob)  AS ActuarialLob,
			SUM(Accrued_GrossIBNR) as GrossAccruedUltimate,
			SUM(Accrued_CededIBNR) as CededAccruedUltimate
		INTO 
			#tmpCurrentQTR_AccruedUltimate_Euro
		FROM
			IBNR.dbo.IBNR_WorkTable_Monthly_Final T1 LEFT OUTER JOIN
			IBNR.dbo.MAP_ActuarialLob T2 ON T1.TransactionBranchCode=T2.BranchCode AND T1.Sun_T2_Code=T2.Sun_T2_Code
		WHERE
			SunPeriod=@Current_QTR
			AND AccidentYear=@Current_AccidentYear
			AND AllocationSource=@AllocationSource
		GROUP BY
			COALESCE(T2.ActuarialLob,T1.ActuarialLob) 
			
		-- Get the prior changes for the current accident year
			SELECT
				T1.ActuarialLOB ,
				ISNULL(SUM(GrossIBNRQtrChange),0) as GrossChange_PreviousQTR,
				ISNULL(SUM(CededIBNRQtrChange),0) as CededChange_PreviousQTR
			INTO
				#tmpPreviousQTR_Changes_Euro
			FROM
				IBNR.dbo.IBNR_History_Direct_Changes T1
			WHERE
				T1.SunPeriod<@Current_QTR AND AccidentYear=@Current_AccidentYear
				AND AllocationSource=@AllocationSource
			GROUP BY 
				T1.ActuarialLOB 
				

		INSERT INTO ibnr.dbo.Adjustments_Qtr
			(
			Adj_Qtr_SubmitDate, 
			Adj_Qtr_Period, 
			Adj_Qtr_Accident_Year, 
			Adj_Qtr_Reserve_Group, 
			Adj_Qtr_Branch_Code, 
			Adj_Qtr_Gross_IBNR, 
			Adj_Qtr_Ceded_IBNR, 
			Adj_Qtr_Mapping_Key, 
			PolicySource, 
			Region	,
			AdhocAllocationFlag,
			GrossResUSDFX,
			GrossPaidUSD,
			CededResUSDFX,
			CededPaidUSD,
			CAY_PriorQTR_GrossChanges,
			CAY_PriorQTR_CededChanges,
			GrossAccruedUltimate,
			CededAccruedUltimate,
			GrossUltimate,
			CededUltimate				
			)
		SELECT
			GETDATE() as Adj_Qtr_SubmitDate, 
			@Period as Adj_Qtr_Period, 
			T5.[AccidentYear] as Adj_Qtr_Accident_Year, 
			T5.[ReserveGroup] Adj_Qtr_Reserve_Group, 
			NULL as Adj_Qtr_Branch_Code, 
			SUM(ISNULL(GrossAccruedUltimate,0)) - SUM(ISNULL(ClaimReserveUSD,0)) - SUM(ISNULL(ClaimPaidUSD,0)) + SUM(ISNULL(GrossChange_PreviousQTR,0)) + SUM(ISNULL(T5.GrossUltimate,0)) as GrossIBNR_Calc,
			(SUM(ISNULL(CededAccruedUltimate,0)) * -1) - (SUM(ISNULL(ClaimReserveRI_USD,0)) * -1) - (SUM(ISNULL(ClaimPaidRI_USD,0)) * -1) + SUM(ISNULL(CededChange_PreviousQTR,0)) + SUM(ISNULL(T5.CededUltimate,0)) as CededIBNR_Calc,
			NULL as Adj_Qtr_Mapping_Key, 
			'Multiple' as PolicySource, 
			'Euro' as Region	,
			0 as AdhocAllocationFlag,
			SUM(ISNULL(ClaimReserveUSD,0)) AS GrossResUSDFX,
			SUM(ISNULL(ClaimPaidUSD,0)) AS GrossPaidUSD,
			(SUM(ISNULL(ClaimReserveRI_USD,0)) * -1) AS CededResUSDFX,
			(SUM(ISNULL(ClaimPaidRI_USD,0)) * -1) AS CededPaidUSD,
			SUM(ISNULL(GrossChange_PreviousQTR,0)) AS CAY_PriorQTR_GrossChanges,
			SUM(ISNULL(CededChange_PreviousQTR,0)) AS CAY_PriorQTR_CededChanges,
			SUM(ISNULL(GrossAccruedUltimate,0)) AS GrossAccruedUltimate,
			(SUM(ISNULL(CededAccruedUltimate,0)) * -1) AS CededAccruedUltimate,
			 SUM(ISNULL(T5.GrossUltimate,0)) AS GrossUltimate,
			SUM(ISNULL(T5.CededUltimate,0)) AS CededUltimate
		FROM
			(SELECT * FROM IBNR.dbo.stg_ADJ_EuroRegion_Non_Cat WHERE ADJPeriod=@Period and ISNULL(AdhocAllocationFlag,0)=0 AND AccidentYear=@Current_AccidentYear) T5 LEFT OUTER JOIN
			#tmpCurrentQTR_AccruedUltimate_Euro T1 ON
				T5.ReserveGroup=T1.ActuarialLob collate database_default LEFT OUTER JOIN
			#tmpPreviousQTR_Changes_Euro T2 ON
				T5.ReserveGroup=T2.ActuarialLob collate database_default LEFT OUTER JOIN
			#tmpCurrentQTR_Loss_Euro T3 ON
				T5.ReserveGroup=T3.ActuarialLob collate database_default 
		GROUP BY
			T5.AccidentYear,
			T5.ReserveGroup
		ORDER BY 3,2


	END		-- EURO REGION



IF @TableOption IN ('AsiaPac') AND @AdhocAllocationFlag=0
	BEGIN
			-- Keep a copy of the prior version in case of error and the need to manually recall the data
			INSERT INTO IBNR.dbo.Adjustments_Qtr_Deleted
				(Deleted_Date,Adj_Qtr_ID, Adj_Qtr_SubmitDate, Adj_Qtr_Period, Adj_Qtr_Accident_Year, Adj_Qtr_Reserve_Group, Adj_Qtr_Branch_Code, Adj_Qtr_Gross_IBNR, Adj_Qtr_Ceded_IBNR, Adj_Qtr_Mapping_Key, PolicySource, Region,AdhocAllocationFlag,Rpt1CurCode)
			SELECT 
				GETDATE(),Adj_Qtr_ID, Adj_Qtr_SubmitDate, Adj_Qtr_Period, Adj_Qtr_Accident_Year, Adj_Qtr_Reserve_Group, Adj_Qtr_Branch_Code, Adj_Qtr_Gross_IBNR, Adj_Qtr_Ceded_IBNR, Adj_Qtr_Mapping_Key, PolicySource, Region,AdhocAllocationFlag,Rpt1CurCode
			FROM
				IBNR.dbo.Adjustments_Qtr WHERE  Adj_Qtr_Period=@Period and region=@AllocationSource
					AND isnull(AdhocAllocationFlag,0)=0
			
			-- Delete the existing data if it exists before inserting the new calculate data
			DELETE IBNR.dbo.Adjustments_Qtr WHERE Adj_Qtr_Period=@Period and region=@AllocationSource and isnull(AdhocAllocationFlag,0)=0

		
			-- Calculate and insert the IBNR for accident years prior to the current 
			INSERT INTO IBNR.dbo.Adjustments_Qtr
			(
				Adj_Qtr_SubmitDate, 
				Adj_Qtr_Period, 
				Adj_Qtr_Accident_Year, 
				Adj_Qtr_Reserve_Group, 
				Adj_Qtr_Gross_IBNR, 
				Adj_Qtr_Ceded_IBNR, 
				Region,
				AdhocAllocationFlag,
				GrossResUSDFX,
				GrossPaidUSD,
				CededResUSDFX,
				CededPaidUSD,
				GrossUltimate,
				CededUltimate,
				Rpt1CurCode,
				GrossResRpt1,
				GrossPaidRpt1,
				CededResRpt1,
				CededPaidRpt1
			)
			SELECT
				GETDATE() as Adj_Qtr_SubmitDate, 
				@Period as Adj_Qtr_Period, 
				Main.AccidentYear as Adj_Qtr_Accident_Year, 
				Main.ActuarialLob as Adj_Qtr_Reserve_Group, 
				ISNULL(SUM(cast(Main.GrossUltimate as float)),0) - SUM(ISNULL(T2.GrossReserveRpt1,0))- SUM(ISNULL(T2.GrossPaidRpt1,0))  as Adj_Qtr_Gross_IBNR ,
				ISNULL(SUM(ISNULL(cast(Main.CededUltimate as FLOAT),0)),0) + SUM(ISNULL(T2.CededReserveRpt1,0)) + SUM(ISNULL(T2.CededPaidRpt1,0)) as Adj_Qtr_Ceded_IBNR, 
				'AsiaPac' as Region ,
				0 as AdhocAllocationFlag,
				SUM(ISNULL(T2.ClaimReserveUSD_FX,0)) AS GrossResUSDFX,
				SUM(ISNULL(T2.ClaimPaidUSD,0)) AS GrossPaidUSD,
				SUM(ISNULL(T2.ClaimReserve_RI_USD_FX,0)) AS CededResUSDFX,
				SUM(ISNULL(T2.ClaimPaidRIUSD,0)) AS CededPaidUSD,
				SUM(cast(Main.GrossUltimate as float)) AS GrossUltimate,
				SUM(ISNULL(cast(Main.CededUltimate as FLOAT),0)) AS CededUltimate,				
				CASE WHEN ISNULL(Main.Rpt1CurCode,'') IN ('','USD')  THEN 'USD' ELSE Main.Rpt1CurCode END Rpt1CurCode,
				SUM(ISNULL(GrossReserveRpt1,0)) as GrossResRpt1,
				SUM(ISNULL(GrossPaidRpt1,0)) as GrossPaidRpt1,
				SUM(ISNULL(CededReserveRpt1,0)) as CededResRpt1,
				SUM(ISNULL(CededPaidRpt1,0)) as CededPaidRpt1	
			FROM
				IBNR.dbo.stg_ADJ_AsiaPac  Main LEFT OUTER JOIN
				(	SELECT 
						SunPeriod, 
						ActuarialLOB, 
						AccidentYear,
						SUM(ClaimPaidUSD) as ClaimPaidUSD,
						SUM(ClaimPaidRIUSD) as ClaimPaidRIUSD, 
						SUM(ClaimReserveUSD) as ClaimReserveUSD, 
						SUM(ClaimReserveUSD_FX) as ClaimReserveUSD_FX, 
						SUM(ClaimReserve_RI_USD) as ClaimReserve_RI_USD, 
						SUM(ClaimReserve_RI_USD_FX) as ClaimReserve_RI_USD_FX,
						Rpt1CurCode,
						SUM(GrossReserveRpt1) as GrossReserveRpt1,
						SUM(GrossPaidRpt1) as GrossPaidRpt1,
						SUM(CededReserveRpt1) as CededReserveRpt1,
						SUM(CededPaidRpt1) as CededPaidRpt1
					FROM 
						IBNR.dbo.IBNR_WorkTable_ITD_Final 
					WHERE 
						AllocationSource=@AllocationSource 
							AND SunPeriod=@Current_QTR
--							AND PolicySource=@PolicySource
					GROUP BY
						SunPeriod, 
						ActuarialLOB, 
						AccidentYear,
						Rpt1CurCode
				) T2 ON 
					Main.ActuarialLob=t2.ActuarialLOB collate database_default AND
					Main.AccidentYear=T2.AccidentYear AND
					Main.Rpt1CurCode=T2.Rpt1CurCode 
			WHERE
				Main.ADJPeriod=@Period 
				AND Main.AccidentYear<>@Current_AccidentYear
				AND ISNULL(Main.AdhocAllocationFlag,0)=0
			GROUP BY 
				Main.ActuarialLob,
				Main.[AccidentYear],
				Main.Rpt1CurCode
			order by 
				Main.ActuarialLob,
				Main.[AccidentYear],
				Main.Rpt1CurCode



			-- Begining of the current accident year IBNR calcualtion
			-- Get the losses for the current accident year
			SELECT
				ActuarialLOB,
				CASE WHEN ISNULL(Rpt1CurCode,'') IN ('','USD')  THEN 'USD' ELSE Rpt1CurCode END  AS Rpt1CurCode,
				SUM(ISNULL(GrossReserveRpt1,0)) as GrossResRpt1,
				SUM(ISNULL(GrossPaidRpt1,0)) as GrossPaidRpt1,
				SUM(ISNULL(CededReserveRpt1,0)) as CededResRpt1,
				SUM(ISNULL(CededPaidRpt1,0)) as CededPaidRpt1	
			INTO
				#tmpCurrentQTR_Loss_AsiaPac
			FROM	
				IBNR.dbo.IBNR_WorkTable_ITD_Final 
			WHERE
				AllocationSource=@AllocationSource 
				AND AccidentYear=@Current_AccidentYear
				 AND SunPeriod=@Current_QTR
			GROUP BY 
				ActuarialLOB,
				CASE WHEN ISNULL(Rpt1CurCode,'') IN ('','USD')  THEN 'USD' ELSE Rpt1CurCode END 
			ORDER BY
				1,2

			-- Get the Accrued Ultimate values  
			SELECT
				ActuarialLOB ,
				CASE WHEN ISNULL(Rpt1CurCode,'') IN ('','USD')  THEN 'USD' ELSE Rpt1CurCode END  AS Rpt1CurCode,
				SUM(CASE WHEN ISNULL(Rpt1CurCode,'') IN ('','USD') THEN Accrued_GrossIBNR ELSE Accrued_GrossIBNRRpt1 END) as GrossAccruedUltimate,
				SUM(CASE WHEN ISNULL(Rpt1CurCode,'') IN ('','USD') THEN Accrued_CededIBNR ELSE Accrued_CededIBNRRpt1 END) as CededAccruedUltimate
			INTO 
				#tmpCurrentQTR_AccruedUltimate_AsiaPac
			FROM
				IBNR.dbo.IBNR_WorkTable_Monthly_Final 
			WHERE
				SunPeriod=@Current_QTR
				AND AccidentYear=@Current_AccidentYear
				AND AllocationSource=@AllocationSource
			GROUP BY
				CASE WHEN ISNULL(Rpt1CurCode,'') IN ('','USD')  THEN 'USD' ELSE Rpt1CurCode END ,
				ActuarialLOB 
				
			-- Get the prior quater changes
			SELECT
				ActuarialLob,
				CASE WHEN ISNULL(Rpt1CurCode,'') IN ('','USD')  THEN 'USD' ELSE Rpt1CurCode END  AS Rpt1CurCode,
				ISNULL(SUM(CASE WHEN ISNULL(Rpt1CurCode,'') IN ('','USD') THEN GrossIBNRQtrChange ELSE GrossIBNRQtrChangeRpt1 END),0) as GrossChange_PreviousQTR,
				ISNULL(SUM(CASE WHEN ISNULL(Rpt1CurCode,'') IN ('','USD') THEN CededIBNRQtrChange ELSE CededIBNRQtrChangeRpt1 END),0) as CededChange_PreviousQTR
			INTO
				#tmpPreviousQTR_Changes_AsiaPac
			FROM
				IBNR.dbo.IBNR_History_Direct_Changes  
			WHERE
				SunPeriod<@Current_QTR AND AccidentYear=@Current_AccidentYear
				AND AllocationSource=@AllocationSource
			GROUP BY 
				ActuarialLOB ,
				CASE WHEN ISNULL(Rpt1CurCode,'') IN ('','USD')  THEN 'USD' ELSE Rpt1CurCode END 
					


			INSERT INTO ibnr.dbo.Adjustments_Qtr
				(
				Adj_Qtr_SubmitDate, 
				Adj_Qtr_Period, 
				Adj_Qtr_Accident_Year, 
				Adj_Qtr_Reserve_Group, 
				Adj_Qtr_Gross_IBNR, 
				Adj_Qtr_Ceded_IBNR, 
				Region	,
				AdhocAllocationFlag,
				GrossAccruedUltimate,
				GrossResUSDFX,
				GrossPaidUSD,
				CededAccruedUltimate,
				CededResUSDFX,
				CededPaidUSD,
				GrossUltimate,
				CededUltimate,
				CAY_PriorQTR_GrossChanges,
				CAY_PriorQTR_CededChanges,
				Rpt1CurCode,
				GrossResRpt1,
				GrossPaidRpt1,
				CededResRpt1,
				CededPaidRpt1	
				)
			SELECT
				GETDATE() as Adj_Qtr_SubmitDate, 
				@Period as Adj_Qtr_Period, 
				Main.AccidentYear as Adj_Qtr_Accident_Year, 
				Main.ActuarialLob Adj_Qtr_Reserve_Group, 
				SUM(ISNULL(AccT1.GrossAccruedUltimate,0)) - SUM(ISNULL(GrossResRpt1,0)) - SUM(ISNULL(GrossPaidRpt1,0)) + SUM(ISNULL(GrossChange_PreviousQTR,0)) + SUM(ISNULL(Main.GrossUltimate,0)) as GrossIBNR_Calc,
				(SUM(ISNULL(AccT1.CededAccruedUltimate,0)) * -1) - (SUM(ISNULL(CededResRpt1,0)) * -1) - (SUM(ISNULL(CededPaidRpt1,0)) * -1) + SUM(ISNULL(CededChange_PreviousQTR,0)) + SUM(ISNULL(Main.CededUltimate,0)) as CededIBNR_Calc,
				'AsiaPac' as Region	,
				0 as AdhocAllocationFlag,
				SUM(ISNULL(AccT1.GrossAccruedUltimate,0)) AS GrossAccruedUltimate,
				CASE WHEN ISNULL(Main.Rpt1CurCode,'') IN ('','USD') THEN SUM(ISNULL(GrossResRpt1,0)) ELSE 0 END   AS GrossResUSDFX,
				CASE WHEN ISNULL(Main.Rpt1CurCode,'') IN ('','USD') THEN SUM(ISNULL(GrossPaidRpt1,0)) ELSE 0 END   AS GrossPaidUSD,
				(SUM(ISNULL(AccT1.CededAccruedUltimate,0)) * -1) AS CededAccruedUltimate,
				CASE WHEN ISNULL(Main.Rpt1CurCode,'') IN ('','USD') THEN SUM(ISNULL(LossT3.CededResRpt1,0)) ELSE 0 END   AS CededResUSDFX,
				CASE WHEN ISNULL(Main.Rpt1CurCode,'') IN ('','USD') THEN SUM(ISNULL(LossT3.CededPaidRpt1,0)) ELSE 0 END  AS CededPaidUSD,
				SUM(ISNULL(Main.GrossUltimate,0)) AS GrossUltimate,
				SUM(ISNULL(Main.CededUltimate,0)) AS CededUltimate		,		
				SUM(ISNULL(GrossChange_PreviousQTR,0)) AS CAY_PriorQTR_GrossChanges,
				SUM(ISNULL(CededChange_PreviousQTR,0)) AS CAY_PriorQTR_CededChanges,
				ISNULL(Main.Rpt1CurCode,'') AS Rpt1CurCode,
				SUM(ISNULL(GrossResRpt1,0)) AS GrossResRpt1,
				SUM(ISNULL(GrossPaidRpt1,0)) AS GrossPaidRpt1,
				SUM(ISNULL(CededResRpt1,0)) AS CededResRpt1,
				SUM(ISNULL(CededPaidRpt1,0)) * -1 AS CededPaidRpt1
			FROM
				(SELECT * FROM IBNR.dbo.stg_ADJ_AsiaPac WHERE  ADJPeriod=@Period AND AccidentYear=@Current_AccidentYear
							AND ISNULL(AdhocAllocationFlag,0)=0 
				 ) Main LEFT OUTER JOIN
				#tmpCurrentQTR_AccruedUltimate_AsiaPac AccT1 ON
					Main.Rpt1CurCode=AccT1.Rpt1CurCode collate database_default AND
					Main.ActuarialLob=AccT1.ActuarialLob collate database_default LEFT OUTER JOIN
				#tmpPreviousQTR_Changes_AsiaPac T2 ON
					Main.Rpt1CurCode=AccT1.Rpt1CurCode collate database_default AND
					Main.ActuarialLob=AccT1.ActuarialLob collate database_default LEFT OUTER JOIN
				#tmpCurrentQTR_Loss_AsiaPac LossT3 ON
					Main.Rpt1CurCode=LossT3.Rpt1CurCode collate database_default AND
					Main.ActuarialLob=LossT3.ActuarialLob collate database_default 
			GROUP BY
				Main.AccidentYear,
				Main.ActuarialLob,
				ISNULL(Main.Rpt1CurCode,'')
			ORDER BY 3,2

	END	-- End AsiaPac Pre_allocation calc






	IF @TableOption='US Non-Cat' AND @PolicySource in ('DRAGON','GENIUS') AND @AdhocAllocationFlag=0
		BEGIN

			-- Keep a copy of the prior version in case of error and the need to manually recall the data
			INSERT INTO IBNR.dbo.Adjustments_Qtr_Deleted
				(Deleted_Date,Adj_Qtr_ID, Adj_Qtr_SubmitDate, Adj_Qtr_Period, Adj_Qtr_Accident_Year, Adj_Qtr_Reserve_Group, Adj_Qtr_Branch_Code, Adj_Qtr_Gross_IBNR, Adj_Qtr_Ceded_IBNR, Adj_Qtr_Mapping_Key, PolicySource, Region,AdhocAllocationFlag)
			SELECT 
				GETDATE(),Adj_Qtr_ID, Adj_Qtr_SubmitDate, Adj_Qtr_Period, Adj_Qtr_Accident_Year, Adj_Qtr_Reserve_Group, Adj_Qtr_Branch_Code, Adj_Qtr_Gross_IBNR, Adj_Qtr_Ceded_IBNR, Adj_Qtr_Mapping_Key, PolicySource, Region,AdhocAllocationFlag
			FROM
				IBNR.dbo.Adjustments_Qtr WHERE PolicySource = @PolicySource and Adj_Qtr_Period=@Period and region='USA'
					AND isnull(AdhocAllocationFlag,0)=0
			
			-- Delete the existing data if it exists before inserting the new calculate data
			DELETE IBNR.dbo.Adjustments_Qtr WHERE PolicySource = @PolicySource and Adj_Qtr_Period=@Period and region='USA' and isnull(AdhocAllocationFlag,0)=0

		
			-- Calculate and insert the IBNR for accident years prior to the current 
			INSERT INTO IBNR.dbo.Adjustments_Qtr
			(
			Adj_Qtr_SubmitDate, 
			Adj_Qtr_Period, 
			Adj_Qtr_Accident_Year, 
			Adj_Qtr_Reserve_Group, 
			Adj_Qtr_Gross_IBNR, 
			Adj_Qtr_Ceded_IBNR, 
			Adj_Qtr_Mapping_Key, 
			PolicySource,
			Region,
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
				ISNULL(SUM(cast([GrossUltimate] as float)),0) - ISNULL(SUM(ISNULL(T2.ClaimReserveUSD_FX,0)),0) - ISNULL(SUM(ISNULL(T2.ClaimPaidUSD,0)),0)    as Adj_Qtr_Gross_IBNR,
				ISNULL(SUM(ISNULL(cast([CededUltimate] as FLOAT),0)),0) + ISNULL(SUM(ISNULL(T2.ClaimReserve_RI_USD_FX,0)),0) + ISNULL(SUM(ISNULL(T2.ClaimPaidRIUSD,0)),0) as Adj_Qtr_Ceded_IBNR, 
				[MappingKey] as Adj_Qtr_Mapping_Key, 
				@PolicySource as PolicySource,
				'USA' as Region ,
				0 as AdhocAllocationFlag,
				ISNULL(SUM(ISNULL(T2.ClaimReserveUSD_FX,0)),0) AS GrossResUSDFX,
				ISNULL(SUM(ISNULL(T2.ClaimPaidUSD,0)),0) AS GrossPaidUSD,
				ISNULL(SUM(ISNULL(T2.ClaimReserve_RI_USD_FX,0)),0) AS CededResUSDFX,
				ISNULL(SUM(ISNULL(T2.ClaimPaidRIUSD,0)),0) AS CededPaidUSD,
				ISNULL(SUM(cast([GrossUltimate] as float)),0) AS GrossUltimate,
				ISNULL(SUM(ISNULL(cast([CededUltimate] as FLOAT),0)),0) AS CededUltimate				
			FROM
				IBNR.dbo.stg_ADJ_US_Non_Cat  T1 LEFT OUTER JOIN
				(	SELECT 
						SunPeriod, POLICYSOURCE, ActuarialLOB, AccidentYear,
						SUM(ClaimPaidUSD) as ClaimPaidUSD,
						SUM(ClaimPaidRIUSD) as ClaimPaidRIUSD, 
						SUM(ClaimReserveUSD) as ClaimReserveUSD, 
						SUM(ClaimReserveUSD_FX) as ClaimReserveUSD_FX, 
						SUM(ClaimReserve_RI_USD) as ClaimReserve_RI_USD, 
						SUM(ClaimReserve_RI_USD_FX) as ClaimReserve_RI_USD_FX
					FROM 
						IBNR.dbo.IBNR_WorkTable_ITD_Final where AllocationSource=@AllocationSource  AND SunPeriod=@Current_QTR
					GROUP BY
						SunPeriod, POLICYSOURCE, ActuarialLOB, AccidentYear	
				) T2 ON 
					t1.[reservegroup]=t2.ActuarialLOB collate database_default AND
					t1.[AccidentYear]=T2.AccidentYear LEFT OUTER JOIN
				(SELECT DISTINCT MAPPINGKEY, RESERVEGROUP FROM SRC_DRW_DB.dbo.DW_ALLOC_MAPPING_TABLE) T3 ON 
					T1.ReserveGroup=T3.RESERVEGROUP	
			WHERE
				T1.ADJPeriod=@Period and T1.PolicySource=@PolicySource
				AND T1.AccidentYear<>@Current_AccidentYear
				AND ISNULL(T1.AdhocAllocationFlag,0)=0
			GROUP BY 
				T1.[ReserveGroup],
				T3.[MappingKey],
				T1.[AccidentYear]
			order by 
				T1.[ReserveGroup],
				T1.[AccidentYear]


			-- Begining of the current accident year IBNR calcualtion
			-- Get the losses for the current accident year
			SELECT
				PolicySource,
				ActuarialLOB,
				SUM(ISNULL(ClaimReserveUSD_FX,0)) as ClaimReserveUSD,
				SUM(ISNULL(ClaimPaidUSD,0)) as ClaimPaidUSD, 
				SUM(ISNULL(ClaimReserve_RI_USD_FX,0)) as ClaimReserveRI_USD,
				SUM(ISNULL(ClaimPaidRIUSD,0)) as ClaimPaidRI_USD
			INTO
				#tmpCurrentQTR_Loss
			FROM	
				IBNR.dbo.IBNR_WorkTable_ITD_Final 
			WHERE
				AllocationSource=@AllocationSource 
				AND AccidentYear=@Current_AccidentYear
				AND SunPeriod=@Current_QTR
			GROUP BY 
				PolicySource,
				ActuarialLOB
			ORDER BY
				PolicySource,
				ActuarialLOB

			-- Get the Accrued Ultimate values  
			SELECT
				PolicySource,
				CASE  
					WHEN T1.TransactionInsurerCode='DNA' AND T1.RiskLocationCountry='CANADA' AND T2.RESERVEGROUP IS NOT NULL AND ISNULL(T1.AwwFlag,'N')<>'Y' THEN T2.RESERVEGROUP +'-CAN'  COLLATE DATABASE_DEFAULT 
					WHEN PolicySource='DRAGON' AND T2.RESERVEGROUP IS NOT NULL AND ISNULL(T1.AwwFlag,'N')<>'Y' THEN T2.RESERVEGROUP COLLATE DATABASE_DEFAULT 
					ELSE T1.ActuarialLOB 
				END  as ActuarialLOB,
				SUM(Accrued_GrossIBNR) as GrossAccruedUltimate,
				SUM(Accrued_CededIBNR) as CededAccruedUltimate,
				SUM(EarnPremUSD) as EP
			INTO 
				#tmpCurrentQTR_AccruedUltimate
			FROM
				IBNR.dbo.IBNR_WorkTable_Monthly_Final T1 LEFT OUTER JOIN
				SRC_DRW_DB.dbo.DW_ALLOC_MAPPING_TABLE T2
					ON T1.FinProdGroup=T2.FINANCIAL_PRODUCT_GRP
			WHERE
				SunPeriod=@Current_QTR
				AND AccidentYear=@Current_AccidentYear
				AND AllocationSource=@AllocationSource
			GROUP BY
				PolicySource,
				CASE  
					WHEN T1.TransactionInsurerCode='DNA' AND T1.RiskLocationCountry='CANADA' AND T2.RESERVEGROUP IS NOT NULL AND ISNULL(T1.AwwFlag,'N')<>'Y' THEN T2.RESERVEGROUP +'-CAN'  COLLATE DATABASE_DEFAULT 
					WHEN PolicySource='DRAGON' AND T2.RESERVEGROUP IS NOT NULL AND ISNULL(T1.AwwFlag,'N')<>'Y' THEN T2.RESERVEGROUP COLLATE DATABASE_DEFAULT 
					ELSE T1.ActuarialLOB 
				END
				
			-- Get the prior quater changes
			SELECT
				PolicySource,
				CASE  
					WHEN T1.TransactionInsurerCode='DNA' AND T1.RiskLocationCountry='CANADA' AND T2.RESERVEGROUP IS NOT NULL AND ISNULL(T1.AwwFlag,'N')<>'Y' THEN T2.RESERVEGROUP +'-CAN'  COLLATE DATABASE_DEFAULT 
					WHEN PolicySource='DRAGON' AND T2.RESERVEGROUP IS NOT NULL AND ISNULL(T1.AwwFlag,'N')<>'Y' THEN T2.RESERVEGROUP COLLATE DATABASE_DEFAULT 
					ELSE T1.ActuarialLOB 
				END as ActuarialLob,
				ISNULL(SUM(GrossIBNRQtrChange),0) as GrossChange_PreviousQTR,
				ISNULL(SUM(CededIBNRQtrChange),0) as CededChange_PreviousQTR
			INTO
				#tmpPreviousQTR_Changes
			FROM
				IBNR.dbo.IBNR_History_Direct_Changes T1 LEFT OUTER JOIN
				SRC_DRW_DB.dbo.DW_ALLOC_MAPPING_TABLE T2
					ON T1.FinProdGroup=T2.FINANCIAL_PRODUCT_GRP
			WHERE
				T1.SunPeriod<@Current_QTR AND AccidentYear=@Current_AccidentYear
--				AND ISNULL(AwwFlag,'N')='N'
				AND AllocationSource=@AllocationSource
			GROUP BY 
				PolicySource,
				CASE  
					WHEN T1.TransactionInsurerCode='DNA' AND T1.RiskLocationCountry='CANADA' AND T2.RESERVEGROUP IS NOT NULL AND ISNULL(T1.AwwFlag,'N')<>'Y' THEN T2.RESERVEGROUP +'-CAN'  COLLATE DATABASE_DEFAULT 
					WHEN PolicySource='DRAGON' AND T2.RESERVEGROUP IS NOT NULL AND ISNULL(T1.AwwFlag,'N')<>'Y' THEN T2.RESERVEGROUP COLLATE DATABASE_DEFAULT 
					ELSE T1.ActuarialLOB 
				END

			INSERT INTO ibnr.dbo.Adjustments_Qtr
				(
				Adj_Qtr_SubmitDate, 
				Adj_Qtr_Period, 
				Adj_Qtr_Accident_Year, 
				Adj_Qtr_Reserve_Group, 
				Adj_Qtr_Gross_IBNR, 
				Adj_Qtr_Ceded_IBNR, 
				PolicySource, 
				Region	,
				AdhocAllocationFlag,
				GrossAccruedUltimate,
				GrossResUSDFX,
				GrossPaidUSD,
				CededAccruedUltimate,
				CededResUSDFX,
				CededPaidUSD,
				GrossUltimate,
				CededUltimate,
				CAY_PriorQTR_GrossChanges,
				CAY_PriorQTR_CededChanges
				)
			SELECT
				GETDATE() as Adj_Qtr_SubmitDate, 
				@Period as Adj_Qtr_Period, 
				T5.[AccidentYear] as Adj_Qtr_Accident_Year, 
				T5.[ReserveGroup] Adj_Qtr_Reserve_Group, 
				SUM(ISNULL(GrossAccruedUltimate,0)) - SUM(ISNULL(ClaimReserveUSD,0)) - SUM(ISNULL(ClaimPaidUSD,0)) + SUM(ISNULL(GrossChange_PreviousQTR,0)) + SUM(ISNULL(T5.GrossUltimate,0)) as GrossIBNR_Calc,
				(SUM(ISNULL(CededAccruedUltimate,0)) * -1) - (SUM(ISNULL(ClaimReserveRI_USD,0)) * -1) - (SUM(ISNULL(ClaimPaidRI_USD,0)) * -1) + SUM(ISNULL(CededChange_PreviousQTR,0)) + SUM(ISNULL(T5.CededUltimate,0)) as CededIBNR_Calc,
				@PolicySource as PolicySource, 
				'USA' as Region	,
				0 as AdhocAllocationFlag,
				SUM(ISNULL(GrossAccruedUltimate,0)) AS GrossAccruedUltimate,
				SUM(ISNULL(ClaimReserveUSD,0)) AS GrossResUSDFX,
				SUM(ISNULL(ClaimPaidUSD,0)) AS GrossPaidUSD,
				(SUM(ISNULL(CededAccruedUltimate,0)) * -1) AS CededAccruedUltimate,
				SUM(ISNULL(ClaimReserveRI_USD,0)) AS CededResUSDFX,
				SUM(ISNULL(ClaimPaidRI_USD,0)) * -1 AS CededPaidUSD,
				SUM(ISNULL(T5.GrossUltimate,0)) AS GrossUltimate,
				SUM(ISNULL(T5.CededUltimate,0)) AS CededUltimate		,		
				SUM(ISNULL(GrossChange_PreviousQTR,0)) AS CAY_PriorQTR_GrossChanges,
				SUM(ISNULL(CededChange_PreviousQTR,0)) AS CAY_PriorQTR_CededChanges
			FROM
				(SELECT * FROM IBNR.dbo.stg_ADJ_US_Non_Cat WHERE PolicySource=@PolicySource AND ADJPeriod=@Period AND AccidentYear=@Current_AccidentYear
							AND ISNULL(AdhocAllocationFlag,0)=0
				 ) T5 LEFT OUTER JOIN
				#tmpCurrentQTR_AccruedUltimate T1 ON
					T5.PolicySource=T1.PolicySource collate database_default AND
					T5.ReserveGroup=T1.ActuarialLob collate database_default LEFT OUTER JOIN
				#tmpPreviousQTR_Changes T2 ON
					T5.PolicySource=T2.PolicySource  collate database_default AND
					T5.ReserveGroup=T2.ActuarialLob collate database_default LEFT OUTER JOIN
				#tmpCurrentQTR_Loss T3 ON
					T5.PolicySource=T3.PolicySource collate database_default AND
					T5.ReserveGroup=T3.ActuarialLob collate database_default 
			GROUP BY
				T5.PolicySource,
				T5.AccidentYear,
				T5.ReserveGroup
			ORDER BY 3,2
		END  -- US Non Cat for Dragon or Genius 
	
	IF @TableOption='US Cat' AND @PolicySource in ('DRAGON', 'GENIUS')  AND @AdhocAllocationFlag=0
		BEGIN

			-- Save the rows about to be deleted by this upload and calculation			
			INSERT INTO IBNR.dbo.Adjustments_Qtr_US_CAT_Deleted
				(Deleted_date,Adj_Qtr_CAT_ID, Adj_Qtr_SubmitDate, PolicySource, Adj_Qtr_Period, Adj_Qtr_Accident_Year, Adj_Qtr_Reserve_Group, Insurer, Adj_Qtr_Branch, CATCODE, StateCode, ASLOB, Adj_Qtr_Gross_IBNR, Adj_Qtr_Ceded_IBNR, AdhocAllocationFlag, GrossResUSDFX, GrossPaidUSD, CededResUSDFX, CededPaidUSD, GrossUltimate, CededUltimate, CAY_PriorQTR_GrossChanges, CAY_PriorQTR_CededChanges, CededPolicyNumber)
			SELECT 
				GETDATE(),Adj_Qtr_CAT_ID, Adj_Qtr_SubmitDate, PolicySource, Adj_Qtr_Period, Adj_Qtr_Accident_Year, Adj_Qtr_Reserve_Group, Insurer, Adj_Qtr_Branch, CATCODE, StateCode, ASLOB, Adj_Qtr_Gross_IBNR, Adj_Qtr_Ceded_IBNR, AdhocAllocationFlag,  GrossResUSDFX, GrossPaidUSD, CededResUSDFX, CededPaidUSD, GrossUltimate, CededUltimate, CAY_PriorQTR_GrossChanges, CAY_PriorQTR_CededChanges, CededPolicyNumber
			FROM IBNR.dbo.Adjustments_Qtr_US_CAT
			 WHERE Adj_Qtr_Period=@Period and PolicySource=@PolicySource AND ISNULL(AdhocAllocationFlag,0)=0
		
			DELETE ibnr.dbo.Adjustments_Qtr_US_CAT WHERE Adj_Qtr_Period=@Period and PolicySource=@PolicySource AND ISNULL(AdhocAllocationFlag,0)=0

				
			------------------------------------------------------------------
			-- Non Bermuda - US Cat with state code and ASLOB
			------------------------------------------------------------------

			-- Calculation of IBNR for all accident years except the current one
		IF @PolicySource='DRAGON'
			BEGIN
				INSERT INTO ibnr.dbo.Adjustments_Qtr_US_CAT
					(
					Adj_Qtr_SubmitDate, 
					PolicySource, 
					Adj_Qtr_Period, 
					Adj_Qtr_Accident_Year, 
					Adj_Qtr_Reserve_Group, 
					CATCODE, 
					StateCode, 
					ASLOB, 
					Adj_Qtr_Gross_IBNR, 
					Adj_Qtr_Ceded_IBNR,
					AdhocAllocationFlag,
					GrossResUSDFX,
					GrossPaidUSD,
					CededResUSDFX,
					CededPaidUSD,
					GrossUltimate,
					CededUltimate,
					CededPolicyNumber				
					)
				SELECT
					GETDATE() as Adj_Qtr_SubmitDate, 
					@PolicySource as PolicySource,
					@Period as Adj_Qtr_Period, 
					COALESCE(ADJ.AccidentYear,ITD_Loss.AccidentYear) as Adj_Qtr_Accident_Year ,
					COALESCE(ADJ.ReserveGroup,ITD_Loss.ActuarialLOB) as Adj_Qtr_Reserve_Group,
					COALESCE(ADJ.CatCode COLLATE DATABASE_DEFAULT,ITD_Loss.CATCODE COLLATE DATABASE_DEFAULT) as CATCODE,
					COALESCE(ADJ.StateCode  COLLATE DATABASE_DEFAULT,ITD_Loss.StateCode COLLATE DATABASE_DEFAULT) as StateCode,
					COALESCE(ADJ.ASLOB  COLLATE DATABASE_DEFAULT,ITD_Loss.ASLOB  COLLATE DATABASE_DEFAULT) as ASLOB,
					ISNULL(SUM(cast(ADJ.GrossUltimate as float)),0) - ISNULL(SUM(ISNULL(ITD_Loss.ClaimReserveUSD_FX,0)),0) - ISNULL(SUM(ISNULL(ITD_Loss.ClaimPaidUSD,0)),0)  as GrossIBNR,
					ISNULL(SUM(ISNULL(cast(ADJ.CededUltimate AS FLOAT),0)),0) + ISNULL(SUM(ISNULL(ITD_Loss.ClaimReserve_RI_USD_FX,0)),0) + ISNULL(SUM(ISNULL(ITD_Loss.ClaimPaidRIUSD,0)),0) as CededIBNR,
					0 as AdhocAllocationFlag,
					ISNULL(SUM(ISNULL(ITD_Loss.ClaimReserveUSD_FX,0)),0) AS GrossResUSDFX,
					ISNULL(SUM(ISNULL(ITD_Loss.ClaimPaidUSD,0)),0)  AS GrossPaidUSD,
					ISNULL(SUM(ISNULL(ITD_Loss.ClaimReserve_RI_USD_FX,0)),0) CededResUSDFX,
					ISNULL(SUM(ISNULL(ITD_Loss.ClaimPaidRIUSD,0)),0) AS CededPaidUSD,
					ISNULL(SUM(cast(ADJ.GrossUltimate as float)),0) AS GrossUltimate,
					ISNULL(SUM(ISNULL(cast(ADJ.CededUltimate as FLOAT),0)),0) AS CededUltimate,
					COALESCE(NULLIF(ADJ.CededPolicyNumber,'')  COLLATE DATABASE_DEFAULT,ITD_Loss.CededPolicyNumber  COLLATE DATABASE_DEFAULT,'Uncoded') AS CededPolicyNumber		
				FROM
					(
					SELECT * FROM IBNR.dbo.stg_ADJ_US_Cat 
						WHERE 
							ADJPeriod=@Period AND 
							PolicySource=@PolicySource and 
							AccidentYear<>@Current_AccidentYear
							AND ISNULL(AdhocAllocationFlag,0)=0
							AND ISNULL(InsurerCode,'-9999') NOT IN ('AWAC','AWSW')
							AND ISNULL(BranchCode,'-9999') NOT IN ('BERMUDA','BDA','LLYBDA')
					) ADJ  FULL OUTER JOIN
					(
					SELECT 
						ActuarialLob, 
						AccidentYear, 
						CATCODE, 
						StateCode,
						ASLOB,
						CededPolicyNumber,
						SUM(ClaimReserveUSD_FX) as ClaimReserveUSD_FX, 
						SUM(ClaimPaidUSD) as ClaimPaidUSD,
						SUM(ClaimReserve_RI_USD_FX) as ClaimReserve_RI_USD_FX, 
						SUM(ClaimPaidRIUSD) as ClaimPaidRIUSD
					FROM 
						IBNR.dbo.IBNR_Worktable_ITD_US_CAT 
					WHERE 
						AllocationSource='US CAT' 
						AND SunPeriod=@Current_QTR
						AND PolicySource=@PolicySource
						AND AccidentYear<>@Current_AccidentYear
					GROUP BY 
						ActuarialLob, 
						AccidentYear,
						CATCODE,	
						StateCode,
						ASLOB,
						CededPolicyNumber
					) ITD_Loss ON 
					ADJ.reservegroup=ITD_Loss.ActuarialLOB collate database_default AND
					ADJ.AccidentYear=ITD_Loss.AccidentYear AND
					ADJ.catCode=ITD_Loss.CatCode collate DATABASE_DEFAULT AND
					ADJ.StateCode=ITD_Loss.StateCOde COLLATE DATABASE_DEFAULT AND
					ADJ.ASLOB=ITD_Loss.Aslob COLLATE DATABASE_DEFAULT AND
					ISNULL(NULLIF(ADJ.CededPolicyNumber,''),'Uncoded') = ISNULL(NULLIF(ITD_Loss.CededPolicyNumber,''),'Uncoded')  COLLATE DATABASE_DEFAULT
				GROUP BY 
					COALESCE(ADJ.AccidentYear COLLATE DATABASE_DEFAULT,ITD_Loss.AccidentYear COLLATE DATABASE_DEFAULT) ,
					COALESCE(ADJ.ReserveGroup COLLATE DATABASE_DEFAULT,ITD_Loss.ActuarialLOB COLLATE DATABASE_DEFAULT) ,
					COALESCE(ADJ.CatCode  COLLATE DATABASE_DEFAULT,ITD_Loss.CATCODE  COLLATE DATABASE_DEFAULT),
					COALESCE(ADJ.StateCode COLLATE DATABASE_DEFAULT,ITD_Loss.StateCode COLLATE DATABASE_DEFAULT),
					COALESCE(ADJ.ASLOB COLLATE DATABASE_DEFAULT,ITD_Loss.ASLOB COLLATE DATABASE_DEFAULT) ,
					COALESCE(NULLIF(ADJ.CededPolicyNumber,'')  COLLATE DATABASE_DEFAULT,ITD_Loss.CededPolicyNumber  COLLATE DATABASE_DEFAULT,'Uncoded')
				order by 
					COALESCE(ADJ.AccidentYear COLLATE DATABASE_DEFAULT,ITD_Loss.AccidentYear COLLATE DATABASE_DEFAULT) ,
					COALESCE(ADJ.ReserveGroup COLLATE DATABASE_DEFAULT,ITD_Loss.ActuarialLOB COLLATE DATABASE_DEFAULT) ,
					COALESCE(ADJ.CatCode  COLLATE DATABASE_DEFAULT,ITD_Loss.CATCODE  COLLATE DATABASE_DEFAULT),
					COALESCE(ADJ.StateCode COLLATE DATABASE_DEFAULT,ITD_Loss.StateCode COLLATE DATABASE_DEFAULT),
					COALESCE(ADJ.ASLOB COLLATE DATABASE_DEFAULT,ITD_Loss.ASLOB COLLATE DATABASE_DEFAULT) ,
					COALESCE(NULLIF(ADJ.CededPolicyNumber,'')  COLLATE DATABASE_DEFAULT,ITD_Loss.CededPolicyNumber  COLLATE DATABASE_DEFAULT,'Uncoded')

		END

		IF @PolicySource ='GENIUS'
		BEGIN
			INSERT INTO ibnr.dbo.Adjustments_Qtr_US_CAT
				(
				Adj_Qtr_SubmitDate, 
				PolicySource, 
				Adj_Qtr_Period, 
				Adj_Qtr_Accident_Year, 
				Adj_Qtr_Reserve_Group, 
				CATCODE, 
				StateCode, 
				ASLOB, 
				Adj_Qtr_Gross_IBNR, 
				Adj_Qtr_Ceded_IBNR,
				AdhocAllocationFlag,
				GrossResUSDFX,
				GrossPaidUSD,
				CededResUSDFX,
				CededPaidUSD,
				GrossUltimate,
				CededUltimate,
				CededPolicyNumber				
				)
			SELECT
				GETDATE() as Adj_Qtr_SubmitDate, 
				T1.PolicySource as PolicySource,
				@Period as Adj_Qtr_Period, 
				T1.[AccidentYear] as Adj_Qtr_Accident_Year ,
				T1.[ReserveGroup] as Adj_Qtr_Reserve_Group,
				T1.CatCode as CATCODE,
				T1.StateCode as StateCode,
				T1.ASLOB as ASLOB,
				ISNULL(SUM(cast([GrossUltimate] as float)),0) - ISNULL(SUM(ISNULL(T2.ClaimReserveUSD_FX,0)),0) - ISNULL(SUM(ISNULL(T2.ClaimPaidUSD,0)),0)  as GrossIBNR,
				ISNULL(SUM(ISNULL(cast([CededUltimate] as FLOAT),0)),0) + ISNULL(SUM(ISNULL(T2.ClaimReserve_RI_USD_FX,0)),0) + ISNULL(SUM(ISNULL(T2.ClaimPaidRIUSD,0)),0) as CededIBNR,
				0 as AdhocAllocationFlag,
				ISNULL(SUM(ISNULL(T2.ClaimReserveUSD_FX,0)),0) AS GrossResUSDFX,
				ISNULL(SUM(ISNULL(T2.ClaimPaidUSD,0)),0)  AS GrossPaidUSD,
				ISNULL(SUM(ISNULL(T2.ClaimReserve_RI_USD_FX,0)),0) CededResUSDFX,
				ISNULL(SUM(ISNULL(T2.ClaimPaidRIUSD,0)),0) AS CededPaidUSD,
				ISNULL(SUM(cast([GrossUltimate] as float)),0) AS GrossUltimate,
				ISNULL(SUM(ISNULL(cast([CededUltimate] as FLOAT),0)),0) AS CededUltimate,
				COALESCE(NULLIF(T1.CededPolicyNumber,'') COLLATE DATABASE_DEFAULT,T2.CededPolicyNumber  COLLATE DATABASE_DEFAULT,'Uncoded') AS CededPolicyNumber		
			FROM
				(
				SELECT * FROM IBNR.dbo.stg_ADJ_US_Cat 
					WHERE 
						ADJPeriod=@Period AND 
						PolicySource=@PolicySource and 
						AccidentYear<>@Current_AccidentYear
						AND ISNULL(AdhocAllocationFlag,0)=0
						AND ISNULL(InsurerCode,'-9999')  NOT IN ('AWAC','AWSW','AWAL')
						AND ISNULL(BranchCode,'-9999')  NOT IN ('BERMUDA','BDA','LLYBDA')
				) T1 LEFT OUTER JOIN
				(
				SELECT 
					ActuarialLob, 
					AccidentYear, CATCODE, 
					CededPolicyNumber,
					SUM(ClaimReserveUSD_FX) as ClaimReserveUSD_FX, 
					SUM(ClaimPaidUSD) as ClaimPaidUSD,
					SUM(ClaimReserve_RI_USD_FX) as ClaimReserve_RI_USD_FX, 
					SUM(ClaimPaidRIUSD) as ClaimPaidRIUSD
				FROM 
					IBNR.dbo.IBNR_Worktable_ITD_US_CAT 
				WHERE 
					AllocationSource='US CAT' 
					AND SunPeriod=@Current_QTR
					AND PolicySource =@PolicySource							
					AND AccidentYear<>@Current_AccidentYear
				GROUP BY 
					ActuarialLob, AccidentYear,CATCODE,CededPolicyNumber
				) T2 ON 
				t1.[reservegroup]=t2.ActuarialLOB collate database_default AND
				t1.[AccidentYear]=T2.AccidentYear AND
				t1.catCode=T2.CatCode collate DATABASE_DEFAULT AND
				ISNULL(NULLIF(t1.CededPolicyNumber,''),'Uncoded') = ISNULL(T2.CededPolicyNumber,'Uncoded')  COLLATE DATABASE_DEFAULT
			GROUP BY 
				T1.PolicySource,
				T1.[ReserveGroup],
				T1.[AccidentYear],
				T1.CatCode,
				T1.StateCode,
				T1.ASLOB,
				COALESCE(NULLIF(T1.CededPolicyNumber,'')  COLLATE DATABASE_DEFAULT,T2.CededPolicyNumber  COLLATE DATABASE_DEFAULT,'Uncoded') 
			order by 
				T1.PolicySource,
				T1.[ReserveGroup],
				T1.[AccidentYear],
				T1.CatCode,
				T1.StateCode,
				T1.ASLOB,
				COALESCE(NULLIF(T1.CededPolicyNumber,'')  COLLATE DATABASE_DEFAULT,T2.CededPolicyNumber  COLLATE DATABASE_DEFAULT,'Uncoded') 
		END




			-- Calculation of IBNR for the current accident year
			-- Get the ITD losses for current accident year calc
			SELECT
				PolicySource,
				ActuarialLOB,
				CATCODE, 
				StateCode,
				ASLOB,
				CededPolicyNumber,
				SUM(ISNULL(ClaimReserveUSD_FX,0)) as ClaimReserveUSD,
				SUM(ISNULL(ClaimPaidUSD,0)) as ClaimPaidUSD, 
				SUM(ISNULL(ClaimReserve_RI_USD_FX,0)) as ClaimReserveRI_USD,
				SUM(ISNULL(ClaimPaidRIUSD,0)) as ClaimPaidRI_USD
			INTO
				#tmpCurrentQTR_LossCAT 
			FROM	
				IBNR.dbo.IBNR_Worktable_ITD_US_CAT
			WHERE 
				SunPeriod=@Current_QTR
				AND AccidentYear=@Current_AccidentYear
				AND AllocationSource=@AllocationSource
				AND PolicySource=@PolicySource
			GROUP BY 
				PolicySource,
				ActuarialLOB,
				CATCODE,
				StateCode,
				ASLOB,
				CededPolicyNumber
			ORDER BY
				PolicySource,
				ActuarialLOB
				
			-- Get the prior quaters changes for the current accident year
			SELECT
				PolicySource,
				ReserveGroup AS ActuarialLob,
				CatCode,
				ISNULL(SUM(GrossUltimate),0) as GrossChange_PreviousQTR,
				ISNULL(SUM(CededUltimate),0) as CededChange_PreviousQTR,
				StateCode,
				ASLOB AS TransactionASLOB,	
				ISNULL(NULLIF(CededPolicyNumber,''),'Uncoded') AS CededPolicyNumber
			INTO
				#tmpPreviousQTR_ChangesCAT
			FROM
				IBNR.dbo.stg_ADJ_US_Cat 
			WHERE
				ADJPeriod<@Period  
				AND AccidentYear=@Current_AccidentYear
				AND PolicySource=@PolicySource
			GROUP BY 
				PolicySource,
				ReserveGroup ,
				CatCode,
				StateCode,
				ASLOB,
				ISNULL(NULLIF(CededPolicyNumber,''),'Uncoded')



			INSERT INTO ibnr.dbo.Adjustments_Qtr_US_CAT
				(
				Adj_Qtr_SubmitDate, 
				PolicySource, 
				Adj_Qtr_Period, 
				Adj_Qtr_Accident_Year, 
				Adj_Qtr_Reserve_Group, 
				Insurer, 
				Adj_Qtr_Branch, 
				CATCODE, 
				StateCode, 
				ASLOB, 
				Adj_Qtr_Gross_IBNR, 
				Adj_Qtr_Ceded_IBNR,
				AdhocAllocationFlag,
				GrossResUSDFX,
				GrossPaidUSD,
				CededResUSDFX,
				CededPaidUSD,
				CAY_PriorQTR_GrossChanges,
				CAY_PriorQTR_CededChanges,
				GrossUltimate,
				CededUltimate,
				CededPolicyNumber				
				)
			SELECT
				GETDATE() as Adj_Qtr_SubmitDate, 
				T5.PolicySource as PolicySource,
				@Period as Adj_Qtr_Period, 
				T5.[AccidentYear] as Adj_Qtr_Accident_Year, 
				T5.[ReserveGroup] Adj_Qtr_Reserve_Group, 
				NULL as Insurer,
				NULL as Adj_Qtr_Branch,
				T5.CatCode as CATCODE,
				T5.StateCode as StateCode,
				T5.ASLOB as ASLOB,
				SUM(ISNULL(GrossChange_PreviousQTR,0)) + SUM(ISNULL(T5.GrossUltimate,0)) -SUM(ISNULL(ClaimReserveUSD,0)) - SUM(ISNULL(ClaimPaidUSD,0))  as GrossIBNR_Calc,
				SUM(ISNULL(CededChange_PreviousQTR,0)) + SUM(ISNULL(T5.CededUltimate,0))-(SUM(ISNULL(ClaimReserveRI_USD,0)) * -1) - (SUM(ISNULL(ClaimPaidRI_USD,0)) * -1)  as CededIBNR_Calc,
				0 as AdhocAllocationFlag,
				SUM(ISNULL(ClaimReserveUSD,0)) AS GrossResUSDFX,
				SUM(ISNULL(ClaimPaidUSD,0))  AS GrossPaidUSD,
				(SUM(ISNULL(ClaimReserveRI_USD,0)) * -1) AS CededResUSDFX,
				(SUM(ISNULL(ClaimPaidRI_USD,0)) * -1) AS CededPaidUSD,
				SUM(ISNULL(GrossChange_PreviousQTR,0)) AS CAY_PriorQTR_GrossChanges,
				SUM(ISNULL(CededChange_PreviousQTR,0)) AS CAY_PriorQTR_CededChanges,
				SUM(ISNULL(T5.GrossUltimate,0)) AS GrossUltimate,
				SUM(ISNULL(T5.CededUltimate,0)) AS CededUltimate,
				COALESCE(NULLIF(T5.CededPolicyNumber,'')  COLLATE DATABASE_DEFAULT,T3.CededPolicyNumber  COLLATE DATABASE_DEFAULT,'Uncoded') AS CededPolicyNumber		
			FROM
				(SELECT * FROM IBNR.dbo.stg_ADJ_US_Cat 
					WHERE 
						ADJPeriod=@Period and 
						PolicySource=@PolicySource and 
						ISNULL(AdhocAllocationFlag,0)=0	AND 
						AccidentYear=@Current_AccidentYear AND
						ISNULL(InsurerCode,'-9999') NOT IN ('AWAC','AWSW','AWAL') AND
						ISNULL(BranchCode,'-9999') NOT IN ('BERMUDA','BDA','LLYBDA')
				) T5 LEFT OUTER JOIN
				#tmpPreviousQTR_ChangesCAT T2 ON
					T5.PolicySource=T2.PolicySource  collate database_default AND
					T5.ReserveGroup=T2.ActuarialLob collate database_default AND
					T5.CATCODE=T2.CATCODE collate DATABASE_DEFAULT AND
					T5.StateCode=T2.StateCode collate DATABASE_DEFAULT AND
					T5.ASLOB=T2.TransactionASLOB collate DATABASE_DEFAULT AND
					ISNULL(NULLIF(T5.CededPolicyNumber,''),'Uncoded') = ISNULL(T2.CededPolicyNumber,'Uncoded') collate DATABASE_DEFAULT LEFT OUTER JOIN
				#tmpCurrentQTR_LossCAT T3 ON
					T5.PolicySource=T3.PolicySource collate database_default AND
					T5.ReserveGroup=T3.ActuarialLob collate database_default AND
					T5.CATCODE=T3.CATCODE collate DATABASE_DEFAULT AND
					T5.StateCode=T3.StateCode collate DATABASE_DEFAULT AND
					T5.ASLOB=T3.ASLOB collate DATABASE_DEFAULT AND
					ISNULL(NULLIF(T5.CededPolicyNumber,''),'Uncoded') = ISNULL(T3.CededPolicyNumber,'Uncoded') collate DATABASE_DEFAULT
			GROUP BY
				T5.PolicySource,
				T5.AccidentYear,
				T5.ReserveGroup,
				T5.CatCode,
				T5.StateCode,
				T5.ASLOB,
				COALESCE(NULLIF(T5.CededPolicyNumber,'')  COLLATE DATABASE_DEFAULT,T3.CededPolicyNumber  COLLATE DATABASE_DEFAULT,'Uncoded')
			ORDER BY 3,2

------------------------------------------------------------------
-- Bermuda - US Cat with Insurer and Branch Code
------------------------------------------------------------------

		INSERT INTO ibnr.dbo.Adjustments_Qtr_US_CAT
			(
			Adj_Qtr_SubmitDate, 
			Adj_Qtr_Period, 
			Adj_Qtr_Accident_Year, 
			Adj_Qtr_Reserve_Group, 
			Insurer,
			Adj_Qtr_Branch,
			CATCODE,
			Adj_Qtr_Gross_IBNR, 
			Adj_Qtr_Ceded_IBNR, 
			PolicySource,
			AdhocAllocationFlag,
			GrossResUSDFX,
			GrossPaidUSD,
			CededResUSDFX,
			CededPaidUSD,
			GrossUltimate,
			CededUltimate,
			CededPolicyNumber				
			)
		SELECT
			GETDATE() as Adj_Qtr_SubmitDate, 
			@Period as Adj_Qtr_Period, 
			T1.[AccidentYear] as Adj_Qtr_Accident_Year, 
			T1.[ReserveGroup] Adj_Qtr_Reserve_Group, 
			T1.InsurerCode,
			T1.BranchCode,
			T1.CatCode,
			ISNULL(SUM(cast([GrossUltimate] as float)),0) - ISNULL(SUM(ISNULL(T2.ClaimReserveUSD_FX,0)),0) - ISNULL(SUM(ISNULL(T2.ClaimPaidUSD,0)),0)  as Adj_Qtr_Gross_IBNR, 
			ISNULL(SUM(ISNULL(cast([CededUltimate] as FLOAT),0)),0) + ISNULL(SUM(ISNULL(T2.ClaimReserve_RI_USD_FX,0)),0) + ISNULL(SUM(ISNULL(T2.ClaimPaidRIUSD,0)),0) as Adj_Qtr_Ceded_IBNR, 
			@PolicySource as PolicySource,
			0 as AdhocAllocationFlag,
			ISNULL(SUM(ISNULL(T2.ClaimReserveUSD_FX,0)),0) AS GrossResUSDFX,
			ISNULL(SUM(ISNULL(T2.ClaimPaidUSD,0)),0) GrossPaidUSD,
			ISNULL(SUM(ISNULL(T2.ClaimReserve_RI_USD_FX,0)),0) CededResUSDFX,
			ISNULL(SUM(ISNULL(T2.ClaimPaidRIUSD,0)),0) CededPaidUSD,
			SUM(ISNULL(T1.GrossUltimate,0)) AS GrossUltimate,
			SUM(ISNULL(T1.CededUltimate,0)) AS CededUltimate,
			COALESCE(NULLIF(T1.CededPolicyNumber,'')  COLLATE DATABASE_DEFAULT,T2.CededPolicyNumber  COLLATE DATABASE_DEFAULT,'Uncoded') AS CededPolicyNumber		
		FROM 
			IBNR.dbo.stg_ADJ_US_Cat T1
			LEFT OUTER JOIN 
			(
				SELECT 
					SunPeriod, POLICYSOURCE, ActuarialLOB, AccidentYear, BranchCode, InsurerCode, CatCode, CededPolicyNumber,
					SUM(ClaimPaidUSD) as ClaimPaidUSD, 
					SUM(ClaimPaidRIUSD) as ClaimPaidRIUSD, 
					SUM(ClaimReserveUSD) ClaimReserveUSD, 
					SUM(ClaimReserveUSD_FX) ClaimReserveUSD_FX,
					SUM(ClaimReserve_RI_USD) ClaimReserve_RI_USD, 
					SUM(ClaimReserve_RI_USD_FX) as ClaimReserve_RI_USD_FX
				FROM 
					IBNR.dbo.IBNR_WorkTable_ITD_Final_INT_CAT 
				WHERE 
					ISNULL(AwwFlag,'N')='N'
					AND BranchCode IN ('BERMUDA','BDA','LLYBDA')
					AND InsurerCode IN ('AWAC','AWSW','AWAL')
					AND AllocationSource=@AllocationSource
					AND PolicySource in ('GENIUS','OPENBOX')
				GROUP BY 
					SunPeriod, POLICYSOURCE, ActuarialLOB, AccidentYear, BranchCode, InsurerCode, CatCode,CededPolicyNumber
			) T2 ON 
				t1.[reservegroup]=t2.ActuarialLOB collate database_default AND
				t1.[AccidentYear]=T2.AccidentYear AND
				t1.InsurerCode=t2.InsurerCode collate database_default AND
				t1.BranchCode=t2.BranchCode collate database_default AND
				t1.CatCode=t2.CatCode collate database_default  AND 
				ISNULL(NULLIF(t1.CededPolicyNumber,''),'Uncoded') = ISNULL(T2.CededPolicyNumber,'Uncoded')  COLLATE DATABASE_DEFAULT
		WHERE
			(T1.CatCode is not null AND RTRIM(T1.CatCode)<>'')
			AND T1.ADJPeriod=@Period  AND T1.AccidentYear<>@Current_AccidentYear
			AND ISNULL(T1.AdhocAllocationFlag,0)=0
			AND T1.PolicySource=@PolicySource
			AND T1.BranchCode IN ('BERMUDA','BDA','LLYBDA')
			AND T1.InsurerCode IN ('AWAC','AWSW','AWAL')
		GROUP BY 
			T1.[ReserveGroup],
			T1.[AccidentYear],
			T1.InsurerCode,
			T1.BranchCode,
			T1.CatCode,
			COALESCE(NULLIF(T1.CededPolicyNumber,'')  COLLATE DATABASE_DEFAULT,T2.CededPolicyNumber  COLLATE DATABASE_DEFAULT,'Uncoded') 
		order by 
			T1.[ReserveGroup],
			T1.[AccidentYear],
			T1.InsurerCode,
			T1.BranchCode,
			T1.CatCode,
			COALESCE(NULLIF(T1.CededPolicyNumber,'')  COLLATE DATABASE_DEFAULT,T2.CededPolicyNumber  COLLATE DATABASE_DEFAULT,'Uncoded') 

		-- Current year calc
		-- INT Genius
		SELECT
			PolicySource,
			ActuarialLOB,
			InsurerCode,
			BranchCode,
			CATCODE,
			CededPolicyNumber,
			SUM(ISNULL(ClaimReserveUSD_FX,0)) as ClaimReserveUSD,
			SUM(ISNULL(ClaimPaidUSD,0)) as ClaimPaidUSD, 
			SUM(ISNULL(ClaimReserve_RI_USD_FX,0)) as ClaimReserveRI_USD,
			SUM(ISNULL(ClaimPaidRIUSD,0)) as ClaimPaidRI_USD
		INTO
			#tmpCurrentQTR_Loss_BDA_CAT -- select top 10 *
		FROM	
			IBNR.dbo.IBNR_WorkTable_ITD_Final_INT_CAT
		WHERE 
			SunPeriod=@Current_QTR
			AND AccidentYear=@Current_AccidentYear
			AND AllocationSource=@AllocationSource
			AND PolicySource IN ('GENIUS','OPENBOX')
		GROUP BY 
			PolicySource,
			ActuarialLOB,
			InsurerCode,
			BranchCode,
			CATCODE,
			CededPolicyNumber
		ORDER BY
			PolicySource,
			ActuarialLOB,
			InsurerCode,
			BranchCode,
			CATCODE,
			CededPolicyNumber

		-- Get the prior changes for the current accident year
			SELECT
				PolicySource,
				ReserveGroup AS ActuarialLob,
				InsurerCode AS TransactionInsurerCode,
				BranchCode AS TransactionBranchCode,
				CatCode,
				ISNULL(NULLIF(CededPolicyNumber,''),'Uncoded') AS CededPolicyNumber,
				ISNULL(SUM(GrossUltimate),0) as GrossChange_PreviousQTR,
				ISNULL(SUM(CededUltimate),0) as CededChange_PreviousQTR
			INTO
				#tmpPreviousQTR_Changes_BDA_CAT
			FROM
				IBNR.dbo.stg_ADJ_US_Cat 
			WHERE
				ADJPeriod<@Period  
				AND AccidentYear=@Current_AccidentYear
				AND PolicySource IN ('GENIUS','OPENBOX')
				AND InsurerCode IN ('AWAC','AWSW','AWAL')
				AND BranchCode IN ('BDA','BERMUDA','LLYBDA')
			GROUP BY 
				PolicySource,
				ReserveGroup,
				InsurerCode,
				BranchCode,
				CatCode,
				ISNULL(NULLIF(CededPolicyNumber,''),'Uncoded')


/*			FROM
				IBNR.dbo.IBNR_History_Direct_Changes T1
			WHERE
				T1.SunPeriod<@Current_QTR AND AccidentYear=@Current_AccidentYear
				AND AllocationSource='US Cat'
				AND PolicySource IN ('GENIUS','OPENBOX')
				AND T1.TransactionInsurerCode IN ('AWAC','AWSW','AWAL')
				AND T1.TransactionBranchCode IN ('BDA','BERMUDA','LLYBDA')
*/

		INSERT INTO ibnr.dbo.Adjustments_Qtr_US_CAT
			(
			Adj_Qtr_SubmitDate, 
			Adj_Qtr_Period, 
			Adj_Qtr_Accident_Year, 
			Adj_Qtr_Reserve_Group, 
			Insurer,
			Adj_Qtr_Branch,
			CATCODE,
			Adj_Qtr_Gross_IBNR, 
			Adj_Qtr_Ceded_IBNR, 
			PolicySource,
			AdhocAllocationFlag,
			GrossResUSDFX,
			GrossPaidUSD,
			CededResUSDFX,
			CededPaidUSD,
			CAY_PriorQTR_GrossChanges,
			CAY_PriorQTR_CededChanges,
			GrossUltimate,
			CededUltimate	,
			CededPolicyNumber			
			)
		SELECT
			GETDATE() as Adj_Qtr_SubmitDate, 
			@Period as Adj_Qtr_Period, 
			T5.[AccidentYear] as Adj_Qtr_Accident_Year, 
			T5.[ReserveGroup] Adj_Qtr_Reserve_Group, 
			T5.InsurerCode,
			T5.BranchCode,
			T5.CatCode,
			-SUM(ISNULL(ClaimReserveUSD,0)) - SUM(ISNULL(ClaimPaidUSD,0)) + SUM(ISNULL(GrossChange_PreviousQTR,0)) + SUM(ISNULL(T5.GrossUltimate,0)) as GrossIBNR_Calc,
			-(SUM(ISNULL(ClaimReserveRI_USD,0)) * -1) - (SUM(ISNULL(ClaimPaidRI_USD,0)) * -1) + SUM(ISNULL(CededChange_PreviousQTR,0)) + SUM(ISNULL(T5.CededUltimate,0)) as CededIBNR_Calc,
			@PolicySource as PolicySource,
			0 as AdhocAllocationFlag,
			ISNULL(SUM(ISNULL(T2.ClaimReserveUSD,0)),0) AS GrossResUSDFX,
			ISNULL(SUM(ISNULL(T2.ClaimPaidUSD,0)),0) GrossPaidUSD,
			ISNULL(SUM(ISNULL(T2.ClaimReserveRI_USD,0)),0) CededResUSDFX,
			ISNULL(SUM(ISNULL(T2.ClaimPaidRI_USD,0)),0) CededPaidUSD,
			SUM(ISNULL(GrossChange_PreviousQTR,0)) AS CAY_PriorQTR_GrossChanges,
			SUM(ISNULL(CededChange_PreviousQTR,0)) CAY_PriorQTR_CededChanges,
			SUM(ISNULL(T5.GrossUltimate,0)) AS GrossUltimate,
			SUM(ISNULL(T5.CededUltimate,0)) AS CededUltimate,
			COALESCE(NULLIF(T5.CededPolicyNumber,'')  COLLATE DATABASE_DEFAULT,T2.CededPolicyNumber  COLLATE DATABASE_DEFAULT,'Uncoded') AS CededPolicyNumber		
		FROM
			IBNR.dbo.stg_ADJ_US_Cat T5 LEFT OUTER JOIN
			#tmpCurrentQTR_Loss_BDA_CAT T2 ON
--				T5.PolicySource=T2.PolicySource collate database_default AND
				T5.ReserveGroup=T2.ActuarialLob collate database_default AND
				T5.InsurerCode=T2.InsurerCode collate database_default AND
				T5.BranchCode=T2.BranchCode collate database_default AND
				T5.CATCODE=T2.CATCODE collate database_default AND
				ISNULL(NULLIF(T5.CededPolicyNumber,''),'Uncoded') = ISNULL(T2.CededPolicyNumber,'Uncoded') collate DATABASE_DEFAULT LEFT OUTER JOIN
				
			#tmpPreviousQTR_Changes_BDA_CAT T1 ON
--				T5.PolicySource=T1.PolicySource collate database_default AND
				T5.ReserveGroup=T1.ActuarialLob collate database_default AND
				T5.InsurerCode=T1.TransactionInsurerCode collate database_default AND
				T5.BranchCode=T1.TransactionBranchCode collate database_default AND
				T5.CATCODE=T1.CATCODE collate database_default AND
				ISNULL(NULLIF(T5.CededPolicyNumber,''),'Uncoded') = ISNULL(T1.CededPolicyNumber,'Uncoded') collate DATABASE_DEFAULT
		WHERE
			(T5.ADJPeriod=@Period) and (t5.AccidentYear=@Current_AccidentYear)
			and ISNULL(T5.AdhocAllocationFlag,0)=0
			AND T5.PolicySource=@PolicySource
			AND T5.BranchCode IN ('BERMUDA','BDA','LLYBDA')
			AND T5.InsurerCode IN ('AWAC','AWSW','AWAL')
		GROUP BY
			T5.[AccidentYear], 
			T5.[ReserveGroup], 
			T5.InsurerCode,
			T5.BranchCode,
			T5.CatCode,
			COALESCE(NULLIF(T5.CededPolicyNumber,'')  COLLATE DATABASE_DEFAULT,T2.CededPolicyNumber  COLLATE DATABASE_DEFAULT,'Uncoded')



		END  -- @TableOption='US Cat' AND @PolicySource in ('DRAGON', 'GENIUS')


	IF @TableOption='International Non-Cat' AND @PolicySource in ('GENIUS')  AND @AdhocAllocationFlag=0
	BEGIN
	-- INT Genius
			INSERT INTO IBNR.dbo.Adjustments_Qtr_Deleted
				(Deleted_Date,Adj_Qtr_ID, Adj_Qtr_SubmitDate, Adj_Qtr_Period, Adj_Qtr_Accident_Year, Adj_Qtr_Reserve_Group, Adj_Qtr_Branch_Code, Adj_Qtr_Gross_IBNR, Adj_Qtr_Ceded_IBNR, Adj_Qtr_Mapping_Key, PolicySource, Region,AdhocAllocationFlag)
			SELECT 
				GETDATE(),Adj_Qtr_ID, Adj_Qtr_SubmitDate, Adj_Qtr_Period, Adj_Qtr_Accident_Year, Adj_Qtr_Reserve_Group, Adj_Qtr_Branch_Code, Adj_Qtr_Gross_IBNR, Adj_Qtr_Ceded_IBNR, Adj_Qtr_Mapping_Key, PolicySource, Region,AdhocAllocationFlag
			FROM
				IBNR.dbo.Adjustments_Qtr WHERE Adj_Qtr_Period=@Period and Region='INT' and PolicySource in ('GENIUS') and ISNULL(AdhocAllocationFlag,0)=0
		
			DELETE ibnr.dbo.Adjustments_Qtr WHERE Adj_Qtr_Period=@Period and Region='INT' and PolicySource in ('GENIUS') AND isnull(AdhocAllocationFlag,0)=0

		INSERT INTO ibnr.dbo.Adjustments_Qtr
			(
			Adj_Qtr_SubmitDate, 
			Adj_Qtr_Period, 
			Adj_Qtr_Accident_Year, 
			Adj_Qtr_Reserve_Group, 
			Adj_Qtr_Branch_Code, 
			Adj_Qtr_Gross_IBNR, 
			Adj_Qtr_Ceded_IBNR, 
			Adj_Qtr_Mapping_Key, 
			PolicySource, 
			Region	,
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
			T1.[ReserveGroup] Adj_Qtr_Reserve_Group, 
			NULL as Adj_Qtr_Branch_Code, 
			ISNULL(SUM(cast([GrossUltimate] as float)),0) - ISNULL(SUM(ISNULL(T2.ClaimReserveUSD_FX,0)),0) - ISNULL(SUM(ISNULL(T2.ClaimPaidUSD,0)),0)  as Adj_Qtr_Gross_IBNR, 
			ISNULL(SUM(ISNULL(cast([CededUltimate] as FLOAT),0)),0) + ISNULL(SUM(ISNULL(T2.ClaimReserve_RI_USD_FX,0)),0) + ISNULL(SUM(ISNULL(T2.ClaimPaidRIUSD,0)),0) as Adj_Qtr_Ceded_IBNR, 
			NULL as Adj_Qtr_Mapping_Key, 
			@PolicySource as PolicySource, 
			'INT' as Region	,
			0 as AdhocAllocationFlag,
			ISNULL(SUM(ISNULL(T2.ClaimReserveUSD_FX,0)),0) AS GrossResUSDFX,
			ISNULL(SUM(ISNULL(T2.ClaimPaidUSD,0)),0) GrossPaidUSD,
			ISNULL(SUM(ISNULL(T2.ClaimReserve_RI_USD_FX,0)),0) CededResUSDFX,
			ISNULL(SUM(ISNULL(T2.ClaimPaidRIUSD,0)),0) CededPaidUSD,
			SUM(ISNULL(T1.GrossUltimate,0)) AS GrossUltimate,
			SUM(ISNULL(T1.CededUltimate,0)) AS CededUltimate
		FROM 
			IBNR.dbo.stg_ADJ_Int_Non_Cat T1
			LEFT OUTER JOIN
				(	SELECT 
						SunPeriod, POLICYSOURCE, ActuarialLOB, AccidentYear,
						SUM(ClaimPaidUSD) as ClaimPaidUSD,
						SUM(ClaimPaidRIUSD) as ClaimPaidRIUSD, 
						SUM(ClaimReserveUSD) as ClaimReserveUSD, 
						SUM(ClaimReserveUSD_FX) as ClaimReserveUSD_FX, 
						SUM(ClaimReserve_RI_USD) as ClaimReserve_RI_USD, 
						SUM(ClaimReserve_RI_USD_FX) as ClaimReserve_RI_USD_FX
					FROM 
						IBNR.dbo.IBNR_WorkTable_ITD_Final where AllocationSource=@AllocationSource  AND SunPeriod=@Current_QTR
						 --ISNULL(CatCode,'-9999')='-9999' AND POLICYSOURCE=@PolicySource AND ISNULL(AwwFlag,'N')='N'
					GROUP BY
						SunPeriod, POLICYSOURCE, ActuarialLOB, AccidentYear	
				) T2 ON 
				t1.[reservegroup]=t2.ActuarialLOB collate database_default AND
				t1.[AccidentYear]=T2.AccidentYear 
		WHERE 
			T1.ADJPeriod=@Period and T1.PolicySource in (@PolicySource)
			AND T1.AccidentYear<>@Current_AccidentYear
			AND ISNULL(T1.AdhocAllocationFlag,0)=0
		GROUP BY 
			T1.[ReserveGroup],
			T1.[AccidentYear],
			T1.PolicySource
		order by 
			T1.[ReserveGroup],
			T1.[AccidentYear],
			T1.PolicySource


		-- Current Accident Year calcualtion
		-- INT Genius
		SELECT
			PolicySource,
			ActuarialLOB,
			SUM(ISNULL(ClaimReserveUSD_FX,0)) as ClaimReserveUSD,
			SUM(ISNULL(ClaimPaidUSD,0)) as ClaimPaidUSD, 
			SUM(ISNULL(ClaimReserve_RI_USD_FX,0)) as ClaimReserveRI_USD,
			SUM(ISNULL(ClaimPaidRIUSD,0)) as ClaimPaidRI_USD
		INTO
			#tmpCurrentQTR_Loss_INT
		FROM	
			IBNR.dbo.IBNR_WorkTable_ITD_Final 
		WHERE 
			AllocationSource=@AllocationSource
			AND SunPeriod=@Current_QTR
			AND AccidentYear=@Current_AccidentYear
		GROUP BY 
			PolicySource,
			ActuarialLOB
		ORDER BY
			PolicySource,
			ActuarialLOB


		-- Get the Accrued Ultimate values  
		SELECT
			PolicySource,
			CASE WHEN PolicySource='DRAGON' THEN T1.ActuarialLob ELSE COALESCE(T2.ActuarialLob,T1.ActuarialLob)  END AS ActuarialLob,
			SUM(Accrued_GrossIBNR) as GrossAccruedUltimate,
			SUM(Accrued_CededIBNR) as CededAccruedUltimate
		INTO 
			#tmpCurrentQTR_AccruedUltimate_INT
		FROM
			IBNR.dbo.IBNR_WorkTable_Monthly_Final T1 LEFT OUTER JOIN
			IBNR.dbo.MAP_ActuarialLob T2 ON T1.TransactionBranchCode=T2.BranchCode AND T1.Sun_T2_Code=T2.Sun_T2_Code
		WHERE
			SunPeriod=@Current_QTR
			AND AccidentYear=@Current_AccidentYear
			AND AllocationSource=@AllocationSource
		GROUP BY
			PolicySource,
			CASE WHEN PolicySource='DRAGON' THEN T1.ActuarialLob ELSE COALESCE(T2.ActuarialLob,T1.ActuarialLob)  END
			
		-- Get the prior changes for the current accident year
			SELECT
				PolicySource,
				CASE  
					WHEN T1.TransactionInsurerCode='DNA' AND T1.RiskLocationCountry='CANADA' AND T2.RESERVEGROUP IS NOT NULL AND ISNULL(T1.AwwFlag,'N')<>'Y' THEN T2.RESERVEGROUP +'-CAN'  COLLATE DATABASE_DEFAULT 
					WHEN PolicySource='DRAGON' AND T2.RESERVEGROUP IS NOT NULL AND ISNULL(T1.AwwFlag,'N')<>'Y' THEN T2.RESERVEGROUP COLLATE DATABASE_DEFAULT 
					ELSE T1.ActuarialLOB 
				END as ActuarialLob,
				ISNULL(SUM(GrossIBNRQtrChange),0) as GrossChange_PreviousQTR,
				ISNULL(SUM(CededIBNRQtrChange),0) as CededChange_PreviousQTR
			INTO
				#tmpPreviousQTR_Changes_INT
			FROM
				IBNR.dbo.IBNR_History_Direct_Changes T1 LEFT OUTER JOIN
				SRC_DRW_DB.dbo.DW_ALLOC_MAPPING_TABLE T2
					ON T1.FinProdGroup=T2.FINANCIAL_PRODUCT_GRP
			WHERE
				T1.SunPeriod<@Current_QTR AND AccidentYear=@Current_AccidentYear
				AND AllocationSource=@AllocationSource
			GROUP BY 
				PolicySource,
				CASE  
					WHEN T1.TransactionInsurerCode='DNA' AND T1.RiskLocationCountry='CANADA' AND T2.RESERVEGROUP IS NOT NULL AND ISNULL(T1.AwwFlag,'N')<>'Y' THEN T2.RESERVEGROUP +'-CAN'  COLLATE DATABASE_DEFAULT 
					WHEN PolicySource='DRAGON' AND T2.RESERVEGROUP IS NOT NULL AND ISNULL(T1.AwwFlag,'N')<>'Y' THEN T2.RESERVEGROUP COLLATE DATABASE_DEFAULT 
					ELSE T1.ActuarialLOB 
				END

		INSERT INTO ibnr.dbo.Adjustments_Qtr
			(
			Adj_Qtr_SubmitDate, 
			Adj_Qtr_Period, 
			Adj_Qtr_Accident_Year, 
			Adj_Qtr_Reserve_Group, 
			Adj_Qtr_Branch_Code, 
			Adj_Qtr_Gross_IBNR, 
			Adj_Qtr_Ceded_IBNR, 
			Adj_Qtr_Mapping_Key, 
			PolicySource, 
			Region	,
			AdhocAllocationFlag,
			GrossResUSDFX,
			GrossPaidUSD,
			CededResUSDFX,
			CededPaidUSD,
			CAY_PriorQTR_GrossChanges,
			CAY_PriorQTR_CededChanges,
			GrossAccruedUltimate,
			CededAccruedUltimate,
			GrossUltimate,
			CededUltimate				
			)
		SELECT
			GETDATE() as Adj_Qtr_SubmitDate, 
			@Period as Adj_Qtr_Period, 
			T5.[AccidentYear] as Adj_Qtr_Accident_Year, 
			T5.[ReserveGroup] Adj_Qtr_Reserve_Group, 
			NULL as Adj_Qtr_Branch_Code, 
			SUM(ISNULL(GrossAccruedUltimate,0)) - SUM(ISNULL(ClaimReserveUSD,0)) - SUM(ISNULL(ClaimPaidUSD,0)) + SUM(ISNULL(GrossChange_PreviousQTR,0)) + SUM(ISNULL(T5.GrossUltimate,0)) as GrossIBNR_Calc,
			(SUM(ISNULL(CededAccruedUltimate,0)) * -1) - (SUM(ISNULL(ClaimReserveRI_USD,0)) * -1) - (SUM(ISNULL(ClaimPaidRI_USD,0)) * -1) + SUM(ISNULL(CededChange_PreviousQTR,0)) + SUM(ISNULL(T5.CededUltimate,0)) as CededIBNR_Calc,
			NULL as Adj_Qtr_Mapping_Key, 
			@PolicySource as PolicySource, 
			'INT' as Region	,
			0 as AdhocAllocationFlag,
			SUM(ISNULL(ClaimReserveUSD,0)) AS GrossResUSDFX,
			SUM(ISNULL(ClaimPaidUSD,0)) AS GrossPaidUSD,
			(SUM(ISNULL(ClaimReserveRI_USD,0)) * -1) AS CededResUSDFX,
			(SUM(ISNULL(ClaimPaidRI_USD,0)) * -1) AS CededPaidUSD,
			SUM(ISNULL(GrossChange_PreviousQTR,0)) AS CAY_PriorQTR_GrossChanges,
			SUM(ISNULL(CededChange_PreviousQTR,0)) AS CAY_PriorQTR_CededChanges,
			SUM(ISNULL(GrossAccruedUltimate,0)) AS GrossAccruedUltimate,
			(SUM(ISNULL(CededAccruedUltimate,0)) * -1) AS CededAccruedUltimate,
			 SUM(ISNULL(T5.GrossUltimate,0)) AS GrossUltimate,
			SUM(ISNULL(T5.CededUltimate,0)) AS CededUltimate
		FROM
			(SELECT * FROM IBNR.dbo.stg_ADJ_INT_Non_Cat WHERE PolicySource=@PolicySource AND ADJPeriod=@Period and ISNULL(AdhocAllocationFlag,0)=0 AND AccidentYear=@Current_AccidentYear) T5 LEFT OUTER JOIN
			#tmpCurrentQTR_AccruedUltimate_INT T1 ON
				T5.ReserveGroup=T1.ActuarialLob collate database_default LEFT OUTER JOIN
			#tmpPreviousQTR_Changes_INT T2 ON
				T5.ReserveGroup=T2.ActuarialLob collate database_default LEFT OUTER JOIN
			#tmpCurrentQTR_Loss_INT T3 ON
				T5.ReserveGroup=T3.ActuarialLob collate database_default 
		GROUP BY
			T5.PolicySource,
			T5.AccidentYear,
			T5.ReserveGroup
		ORDER BY 3,2


	END

	IF @TableOption='International Cat' AND @PolicySource in ('GENIUS') and @AdhocAllocationFlag=0
	BEGIN


		INSERT INTO IBNR.dbo.Adjustments_Qtr_INT_CAT_Deleted
			(Deleted_Date, Adj_Qtr_CAT_ID, Adj_Qtr_SubmitDate, Adj_Qtr_Period, Adj_Qtr_Accident_Year, Adj_Qtr_Reserve_Group, Insurer, Adj_Qtr_Branch, CATCODE, Adj_Qtr_Gross_IBNR, Adj_Qtr_Ceded_IBNR, Adj_Qtr_Mapping_Key, PolicySource,AdhocAllocationFlag)
		SELECT 
			GETDATE(), Adj_Qtr_CAT_ID, Adj_Qtr_SubmitDate, Adj_Qtr_Period, Adj_Qtr_Accident_Year, Adj_Qtr_Reserve_Group, Insurer, Adj_Qtr_Branch, CATCODE, Adj_Qtr_Gross_IBNR, Adj_Qtr_Ceded_IBNR, Adj_Qtr_Mapping_Key, PolicySource,AdhocAllocationFlag
		FROM
			IBNR.dbo.Adjustments_Qtr_INT_CAT WHERE Adj_Qtr_Period=@Period and PolicySource in ('GENIUS') and ISNULL(AdhocAllocationFlag,0)=0

		DELETE ibnr.dbo.Adjustments_Qtr_INT_CAT WHERE Adj_Qtr_Period=@Period and PolicySource='GENIUS' and ISNULL(AdhocAllocationFlag,0)=0

		INSERT INTO ibnr.dbo.Adjustments_Qtr_INT_CAT
			(
			Adj_Qtr_SubmitDate, 
			Adj_Qtr_Period, 
			Adj_Qtr_Accident_Year, 
			Adj_Qtr_Reserve_Group, 
			Insurer,
			Adj_Qtr_Branch,
			CATCODE,
			Adj_Qtr_Gross_IBNR, 
			Adj_Qtr_Ceded_IBNR, 
			Adj_Qtr_Mapping_Key, 
			PolicySource,
			AdhocAllocationFlag
			)
		SELECT
			GETDATE() as Adj_Qtr_SubmitDate, 
			@Period as Adj_Qtr_Period, 
			T1.[AccidentYear] as Adj_Qtr_Accident_Year, 
			T1.[ReserveGroup] Adj_Qtr_Reserve_Group, 
			T1.Carrier,
			T1.Branch,
			T1.CatCode,
			ISNULL(SUM(cast([GrossUltimate] as float)),0) - ISNULL(SUM(ISNULL(T2.ClaimReserveUSD_FX,0)),0) - ISNULL(SUM(ISNULL(T2.ClaimPaidUSD,0)),0)  as Adj_Qtr_Gross_IBNR, 
			ISNULL(SUM(ISNULL(cast([CededUltimate] as FLOAT),0)),0) + ISNULL(SUM(ISNULL(T2.ClaimReserve_RI_USD_FX,0)),0) + ISNULL(SUM(ISNULL(T2.ClaimPaidRIUSD,0)),0) as Adj_Qtr_Ceded_IBNR, 
			NULL as Adj_Qtr_Mapping_Key, 
			@PolicySource as PolicySource,
			0 as AdhocAllocationFlag
		FROM 
			IBNR.dbo.stg_ADJ_Int_Cat T1
			LEFT OUTER JOIN -- select * from
			(
				SELECT 
					SunPeriod, POLICYSOURCE, ActuarialLOB, AccidentYear, BranchCode, InsurerCode, CatCode, 
					SUM(ClaimPaidUSD) as ClaimPaidUSD, 
					SUM(ClaimPaidRIUSD) as ClaimPaidRIUSD, 
					SUM(ClaimReserveUSD) ClaimReserveUSD, 
					SUM(ClaimReserveUSD_FX) ClaimReserveUSD_FX,
					SUM(ClaimReserve_RI_USD) ClaimReserve_RI_USD, 
					SUM(ClaimReserve_RI_USD_FX) as ClaimReserve_RI_USD_FX
				FROM 
					IBNR.dbo.IBNR_WorkTable_ITD_Final_INT_CAT 
				WHERE 
					AllocationSource=@AllocationSource
					AND SunPeriod=@Current_QTR
					--PolicySource=@PolicySource AND ISNULL(AwwFlag,'N')='N'
				GROUP BY 
					SunPeriod, POLICYSOURCE, ActuarialLOB, AccidentYear, BranchCode, InsurerCode, CatCode
			) T2 ON 
				t1.[reservegroup]=t2.ActuarialLOB collate database_default AND
				t1.[AccidentYear]=T2.AccidentYear AND
				t1.Carrier=t2.InsurerCode collate database_default AND
				t1.Branch=t2.BranchCode collate database_default AND
				t1.CatCode=t2.CatCode collate database_default 
		WHERE
			(T1.CatCode is not null AND RTRIM(T1.CatCode)<>'')
			AND T1.ADJPeriod=@Period  AND T1.AccidentYear<>@Current_AccidentYear
			AND ISNULL(T1.AdhocAllocationFlag,0)=0
		GROUP BY 
			T1.[ReserveGroup],
			T1.[AccidentYear],
			T1.Carrier,
			T1.Branch,
			T1.CatCode
		order by 
			T1.[ReserveGroup],
			T1.[AccidentYear],
			T1.Carrier,
			T1.Branch,
			T1.CatCode

		-- Current year calc
		-- INT Genius
		SELECT
			PolicySource,
			ActuarialLOB,
			InsurerCode,
			BranchCode,
			CATCODE,
			SUM(ISNULL(ClaimReserveUSD_FX,0)) as ClaimReserveUSD,
			SUM(ISNULL(ClaimPaidUSD,0)) as ClaimPaidUSD, 
			SUM(ISNULL(ClaimReserve_RI_USD_FX,0)) as ClaimReserveRI_USD,
			SUM(ISNULL(ClaimPaidRIUSD,0)) as ClaimPaidRI_USD
		INTO
			#tmpCurrentQTR_Loss_INT_CAT
		FROM	
			IBNR.dbo.IBNR_WorkTable_ITD_Final_INT_CAT
		WHERE 
			SunPeriod=@Current_QTR
			AND AccidentYear=@Current_AccidentYear
--			AND ISNULL(AwwFlag,'N')='N'
			AND AllocationSource=@AllocationSource
		GROUP BY 
			PolicySource,
			ActuarialLOB,
			InsurerCode,
			BranchCode,
			CATCODE
		ORDER BY
			PolicySource,
			ActuarialLOB,
			InsurerCode,
			BranchCode,
			CATCODE

		-- Get the prior changes for the current accident year
			SELECT
				PolicySource,
				ActuarialLob,
				TransactionInsurerCode,
				TransactionBranchCode,
				CatCode,
				ISNULL(SUM(GrossIBNRQtrChange),0) as GrossChange_PreviousQTR,
				ISNULL(SUM(CededIBNRQtrChange),0) as CededChange_PreviousQTR
			INTO
				#tmpPreviousQTR_Changes_INT_CAT
			FROM
				IBNR.dbo.IBNR_History_Direct_Changes T1
			WHERE
				T1.SunPeriod<@Current_QTR AND AccidentYear=@Current_AccidentYear
				AND ISNULL(AwwFlag,'N')='N'
				AND AllocationSource='INT Cat'
			GROUP BY 
				PolicySource,
				ActuarialLob,
				TransactionInsurerCode,
				TransactionBranchCode,
				CatCode

		INSERT INTO ibnr.dbo.Adjustments_Qtr_INT_CAT
			(
			Adj_Qtr_SubmitDate, 
			Adj_Qtr_Period, 
			Adj_Qtr_Accident_Year, 
			Adj_Qtr_Reserve_Group, 
			Insurer,
			Adj_Qtr_Branch,
			CATCODE,
			Adj_Qtr_Gross_IBNR, 
			Adj_Qtr_Ceded_IBNR, 
			PolicySource,
			AdhocAllocationFlag
			)
		SELECT
			GETDATE() as Adj_Qtr_SubmitDate, 
			@Period as Adj_Qtr_Period, 
			T5.[AccidentYear] as Adj_Qtr_Accident_Year, 
			T5.[ReserveGroup] Adj_Qtr_Reserve_Group, 
			T5.Carrier,
			T5.Branch,
			T5.CatCode,
			-SUM(ISNULL(ClaimReserveUSD,0)) - SUM(ISNULL(ClaimPaidUSD,0)) + SUM(ISNULL(GrossChange_PreviousQTR,0)) + SUM(ISNULL(T5.GrossUltimate,0)) as GrossIBNR_Calc,
			-(SUM(ISNULL(ClaimReserveRI_USD,0)) * -1) - (SUM(ISNULL(ClaimPaidRI_USD,0)) * -1) + SUM(ISNULL(CededChange_PreviousQTR,0)) + SUM(ISNULL(T5.CededUltimate,0)) as CededIBNR_Calc,
			@PolicySource as PolicySource,
			0 as AdhocAllocationFlag
		FROM
			IBNR.dbo.stg_ADJ_Int_Cat T5 LEFT OUTER JOIN
			#tmpCurrentQTR_Loss_INT_CAT T2 ON
				T5.PolicySource=T2.PolicySource collate database_default AND
				T5.ReserveGroup=T2.ActuarialLob collate database_default AND
				T5.Carrier=T2.InsurerCode collate database_default AND
				T5.Branch=T2.BranchCode collate database_default AND
				T5.CATCODE=T2.CATCODE collate database_default LEFT OUTER JOIN
			#tmpPreviousQTR_Changes_INT_CAT T1 ON
				T5.PolicySource=T1.PolicySource collate database_default AND
				T5.ReserveGroup=T1.ActuarialLob collate database_default AND
				T5.Carrier=T1.TransactionInsurerCode collate database_default AND
				T5.Branch=T1.TransactionBranchCode collate database_default AND
				T5.CATCODE=T1.CATCODE collate database_default 
		WHERE
			(T5.ADJPeriod=@Period) and (t5.AccidentYear=@Current_AccidentYear)
			and ISNULL(T5.AdhocAllocationFlag,0)=0
		GROUP BY
			T5.[AccidentYear], 
			T5.[ReserveGroup], 
			T5.Carrier,
			T5.Branch,
			T5.CatCode
	END


-------------------
-- Adhoc Additions
-------------------
	IF @TableOption='US Non-Cat' AND @PolicySource in ('DRAGON','GENIUS') AND @AdhocAllocationFlag=1
		BEGIN
			-- Keep a copy of the prior version in case of error and the need to manually recall the data
			INSERT INTO IBNR.dbo.Adjustments_Qtr_Deleted
				(Deleted_Date,Adj_Qtr_ID, Adj_Qtr_SubmitDate, Adj_Qtr_Period, Adj_Qtr_Accident_Year, Adj_Qtr_Reserve_Group, Adj_Qtr_Branch_Code, Adj_Qtr_Gross_IBNR, Adj_Qtr_Ceded_IBNR, Adj_Qtr_Mapping_Key, PolicySource, Region,AdhocAllocationFlag)
			SELECT 
				GETDATE(),Adj_Qtr_ID, Adj_Qtr_SubmitDate, Adj_Qtr_Period, Adj_Qtr_Accident_Year, Adj_Qtr_Reserve_Group, Adj_Qtr_Branch_Code, Adj_Qtr_Gross_IBNR, Adj_Qtr_Ceded_IBNR, Adj_Qtr_Mapping_Key, PolicySource, Region,AdhocAllocationFlag
			FROM
				IBNR.dbo.Adjustments_Qtr WHERE PolicySource = @PolicySource and Adj_Qtr_Period=@Period and region='USA'
					AND isnull(AdhocAllocationFlag,0)=1
			
			-- Delete the existing data if it exists before inserting the new calculate data
			DELETE IBNR.dbo.Adjustments_Qtr WHERE PolicySource = @PolicySource and Adj_Qtr_Period=@Period and region='USA' and isnull(AdhocAllocationFlag,0)=1

		
			-- No calculation of IBNR as this in an adhoc addition/subtraction of IBNR/Ultimate
			INSERT INTO IBNR.dbo.Adjustments_Qtr
			(
			Adj_Qtr_SubmitDate, 
			Adj_Qtr_Period, 
			Adj_Qtr_Accident_Year, 
			Adj_Qtr_Reserve_Group, 
			Adj_Qtr_Gross_IBNR, 
			Adj_Qtr_Ceded_IBNR, 
			Adj_Qtr_Mapping_Key, 
			PolicySource,
			Region,
			AdhocAllocationFlag
			)
			SELECT
				GETDATE() as Adj_Qtr_SubmitDate, 
				@Period as Adj_Qtr_Period, 
				T1.[AccidentYear] as Adj_Qtr_Accident_Year, 
				T1.[ReserveGroup] as Adj_Qtr_Reserve_Group, 
				ISNULL(SUM(cast([GrossUltimate] as float)),0)  as Adj_Qtr_Gross_IBNR, 
				ISNULL(SUM(cast([CededUltimate] as FLOAT)),0) as Adj_Qtr_Ceded_IBNR, 
				[MappingKey] as Adj_Qtr_Mapping_Key, 
				@PolicySource as PolicySource,
				'USA' as Region ,
				1 as AdhocAllocationFlag
			FROM
				IBNR.dbo.stg_ADJ_US_Non_Cat T1 LEFT OUTER JOIN
				(SELECT DISTINCT MAPPINGKEY, RESERVEGROUP FROM SRC_DRW_DB.dbo.DW_ALLOC_MAPPING_TABLE) T3 ON 
					T1.ReserveGroup=T3.RESERVEGROUP	
			WHERE
				T1.ADJPeriod=@Period and T1.PolicySource=@PolicySource
				AND ISNULL(T1.AdhocAllocationFlag,0)=1
			GROUP BY 
				T1.[ReserveGroup],
				T3.[MappingKey],
				T1.[AccidentYear]
			order by 
				T1.[ReserveGroup],
				T1.[AccidentYear]

		END
		
		
	IF @TableOption='US Cat' AND @PolicySource in ('DRAGON', 'GENIUS')  AND @AdhocAllocationFlag=1
		BEGIN
			-- Save the rows about to be deleted by this upload and calculation			
			INSERT INTO IBNR.dbo.Adjustments_Qtr_US_CAT_Deleted
				(Deleted_date,Adj_Qtr_CAT_ID, Adj_Qtr_SubmitDate, PolicySource, Adj_Qtr_Period, Adj_Qtr_Accident_Year, Adj_Qtr_Reserve_Group, Insurer, Adj_Qtr_Branch, CATCODE, StateCode, ASLOB, Adj_Qtr_Gross_IBNR, Adj_Qtr_Ceded_IBNR,AdhocAllocationFlag)
			SELECT 
				GETDATE(),Adj_Qtr_CAT_ID, Adj_Qtr_SubmitDate, PolicySource, Adj_Qtr_Period, Adj_Qtr_Accident_Year, Adj_Qtr_Reserve_Group, Insurer, Adj_Qtr_Branch, CATCODE, StateCode, ASLOB, Adj_Qtr_Gross_IBNR, Adj_Qtr_Ceded_IBNR,AdhocAllocationFlag
			FROM IBNR.dbo.Adjustments_Qtr_US_CAT
			 WHERE Adj_Qtr_Period=@Period and PolicySource=@PolicySource AND ISNULL(AdhocAllocationFlag,0)=1
		
			DELETE ibnr.dbo.Adjustments_Qtr_US_CAT WHERE Adj_Qtr_Period=@Period and PolicySource=@PolicySource AND ISNULL(AdhocAllocationFlag,0)=1

				
			-- No calculation of IBNR as this in an adhoc addition/subtraction of IBNR/Ultimate
			INSERT INTO ibnr.dbo.Adjustments_Qtr_US_CAT
				(
				Adj_Qtr_SubmitDate, 
				PolicySource, 
				Adj_Qtr_Period, 
				Adj_Qtr_Accident_Year, 
				Adj_Qtr_Reserve_Group, 
				CATCODE, 
				StateCode, 
				ASLOB, 
				Adj_Qtr_Gross_IBNR, 
				Adj_Qtr_Ceded_IBNR,
				AdhocAllocationFlag
				)
			SELECT
				GETDATE() as Adj_Qtr_SubmitDate, 
				T1.PolicySource as PolicySource,
				@Period as Adj_Qtr_Period, 
				T1.[AccidentYear] as Adj_Qtr_Accident_Year ,
				T1.[ReserveGroup] as Adj_Qtr_Reserve_Group,
				T1.CatCode as CATCODE,
				T1.StateCode as StateCode,
				T1.ASLOB as ASLOB,
				ISNULL(SUM(cast([GrossUltimate] as float)),0) as GrossIBNR,
				ISNULL(SUM(cast([CededUltimate] as FLOAT)),0) as CededIBNR,
				1 as AdhocAllocationFlag
			FROM
				IBNR.dbo.stg_ADJ_US_Cat T1
			WHERE 
				ADJPeriod=@Period AND PolicySource=@PolicySource 
				and ISNULL(AdhocAllocationFlag,0)=1
			GROUP BY 
				T1.PolicySource,
				T1.[ReserveGroup],
				T1.[AccidentYear],
				T1.CatCode,
				T1.StateCode,
				T1.ASLOB
			order by 
				T1.PolicySource,
				T1.[ReserveGroup],
				T1.[AccidentYear],
				T1.CatCode,
				T1.StateCode,
				T1.ASLOB
		END


	IF @TableOption='International Non-Cat' AND @PolicySource in ('GENIUS')  AND @AdhocAllocationFlag=1
		BEGIN
			INSERT INTO IBNR.dbo.Adjustments_Qtr_Deleted
				(Deleted_Date,Adj_Qtr_ID, Adj_Qtr_SubmitDate, Adj_Qtr_Period, Adj_Qtr_Accident_Year, Adj_Qtr_Reserve_Group, Adj_Qtr_Branch_Code, Adj_Qtr_Gross_IBNR, Adj_Qtr_Ceded_IBNR, Adj_Qtr_Mapping_Key, PolicySource, Region,AdhocAllocationFlag)
			SELECT 
				GETDATE(),Adj_Qtr_ID, Adj_Qtr_SubmitDate, Adj_Qtr_Period, Adj_Qtr_Accident_Year, Adj_Qtr_Reserve_Group, Adj_Qtr_Branch_Code, Adj_Qtr_Gross_IBNR, Adj_Qtr_Ceded_IBNR, Adj_Qtr_Mapping_Key, PolicySource, Region,AdhocAllocationFlag
			FROM
				IBNR.dbo.Adjustments_Qtr WHERE Adj_Qtr_Period=@Period and Region='INT' and PolicySource in ('GENIUS') and ISNULL(AdhocAllocationFlag,0)=1
		
			DELETE ibnr.dbo.Adjustments_Qtr WHERE Adj_Qtr_Period=@Period and Region='INT' and PolicySource in ('GENIUS') AND isnull(AdhocAllocationFlag,0)=1

			INSERT INTO ibnr.dbo.Adjustments_Qtr
				(
				Adj_Qtr_SubmitDate, 
				Adj_Qtr_Period, 
				Adj_Qtr_Accident_Year, 
				Adj_Qtr_Reserve_Group, 
				Adj_Qtr_Branch_Code, 
				Adj_Qtr_Gross_IBNR, 
				Adj_Qtr_Ceded_IBNR, 
				Adj_Qtr_Mapping_Key, 
				PolicySource, 
				Region	,
				AdhocAllocationFlag
				)
			SELECT
				GETDATE() as Adj_Qtr_SubmitDate, 
				@Period as Adj_Qtr_Period, 
				T1.[AccidentYear] as Adj_Qtr_Accident_Year, 
				T1.[ReserveGroup] Adj_Qtr_Reserve_Group, 
				NULL as Adj_Qtr_Branch_Code, 
				ISNULL(SUM(cast([GrossUltimate] as float)),0) as Adj_Qtr_Gross_IBNR, 
				ISNULL(SUM(cast([CededUltimate] as FLOAT)),0)  as Adj_Qtr_Ceded_IBNR, 
				NULL as Adj_Qtr_Mapping_Key, 
				@PolicySource as PolicySource, 
				'INT' as Region	,
				1 as AdhocAllocationFlag
			FROM 
				IBNR.dbo.stg_ADJ_Int_Non_Cat T1
			WHERE 
				T1.ADJPeriod=@Period and T1.PolicySource in (@PolicySource)
				AND ISNULL(T1.AdhocAllocationFlag,0)=1
			GROUP BY 
				T1.[ReserveGroup],
				T1.[AccidentYear],
				T1.PolicySource
			order by 
				T1.[ReserveGroup],
				T1.[AccidentYear],
				T1.PolicySource


		END


	IF @TableOption='International Cat' AND @PolicySource in ('GENIUS')  AND @AdhocAllocationFlag=1
		BEGIN
		INSERT INTO IBNR.dbo.Adjustments_Qtr_INT_CAT_Deleted  
			(Deleted_Date, Adj_Qtr_CAT_ID, Adj_Qtr_SubmitDate, Adj_Qtr_Period, Adj_Qtr_Accident_Year, Adj_Qtr_Reserve_Group, Insurer, Adj_Qtr_Branch, CATCODE, Adj_Qtr_Gross_IBNR, Adj_Qtr_Ceded_IBNR, Adj_Qtr_Mapping_Key, PolicySource,AdhocAllocationFlag)
		SELECT 
			GETDATE(), Adj_Qtr_CAT_ID, Adj_Qtr_SubmitDate, Adj_Qtr_Period, Adj_Qtr_Accident_Year, Adj_Qtr_Reserve_Group, Insurer, Adj_Qtr_Branch, CATCODE, Adj_Qtr_Gross_IBNR, Adj_Qtr_Ceded_IBNR, Adj_Qtr_Mapping_Key, PolicySource,AdhocAllocationFlag
		FROM
			IBNR.dbo.Adjustments_Qtr_INT_CAT WHERE Adj_Qtr_Period=@Period and PolicySource in ('GENIUS') and ISNULL(AdhocAllocationFlag,0)=1

		DELETE ibnr.dbo.Adjustments_Qtr_INT_CAT WHERE Adj_Qtr_Period=@Period and PolicySource='GENIUS' and ISNULL(AdhocAllocationFlag,0)=1

		INSERT INTO ibnr.dbo.Adjustments_Qtr_INT_CAT
			(
			Adj_Qtr_SubmitDate, 
			Adj_Qtr_Period, 
			Adj_Qtr_Accident_Year, 
			Adj_Qtr_Reserve_Group, 
			Insurer,
			Adj_Qtr_Branch,
			CATCODE,
			Adj_Qtr_Gross_IBNR, 
			Adj_Qtr_Ceded_IBNR, 
			Adj_Qtr_Mapping_Key, 
			PolicySource,
			AdhocAllocationFlag
			)
		SELECT
			GETDATE() as Adj_Qtr_SubmitDate, 
			@Period as Adj_Qtr_Period, 
			T1.[AccidentYear] as Adj_Qtr_Accident_Year, 
			T1.[ReserveGroup] Adj_Qtr_Reserve_Group, 
			T1.Carrier,
			T1.Branch,
			T1.CatCode,
			ISNULL(SUM(cast([GrossUltimate] as float)),0)  as Adj_Qtr_Gross_IBNR, 
			ISNULL(SUM(cast([CededUltimate] as FLOAT)),0)  as Adj_Qtr_Ceded_IBNR, 
			NULL as Adj_Qtr_Mapping_Key, 
			@PolicySource as PolicySource,
			1 as AdhocAllocationFlag
		FROM 
			IBNR.dbo.stg_ADJ_Int_Cat T1
		WHERE
			(T1.CatCode is not null AND RTRIM(T1.CatCode)<>'')
			AND T1.ADJPeriod=@Period  AND T1.AdhocAllocationFlag=1
		GROUP BY 
			T1.[ReserveGroup],
			T1.[AccidentYear],
			T1.Carrier,
			T1.Branch,
			T1.CatCode
		order by 
			T1.[ReserveGroup],
			T1.[AccidentYear],
			T1.Carrier,
			T1.Branch,
			T1.CatCode


		END



	IF @TableOption='EuroRegion' AND @AdhocAllocationFlag=1
		BEGIN

			INSERT INTO IBNR.dbo.Adjustments_Qtr_Deleted
				(Deleted_Date,Adj_Qtr_ID, Adj_Qtr_SubmitDate, Adj_Qtr_Period, Adj_Qtr_Accident_Year, Adj_Qtr_Reserve_Group, Adj_Qtr_Branch_Code, Adj_Qtr_Gross_IBNR, Adj_Qtr_Ceded_IBNR, Adj_Qtr_Mapping_Key, PolicySource, Region,AdhocAllocationFlag)
			SELECT 
				GETDATE(),Adj_Qtr_ID, Adj_Qtr_SubmitDate, Adj_Qtr_Period, Adj_Qtr_Accident_Year, Adj_Qtr_Reserve_Group, Adj_Qtr_Branch_Code, Adj_Qtr_Gross_IBNR, Adj_Qtr_Ceded_IBNR, Adj_Qtr_Mapping_Key, PolicySource, Region,AdhocAllocationFlag
			FROM
				IBNR.dbo.Adjustments_Qtr WHERE Adj_Qtr_Period=@Period and Region='Euro' and ISNULL(AdhocAllocationFlag,0)=1
		
			DELETE ibnr.dbo.Adjustments_Qtr WHERE Adj_Qtr_Period=@Period and Region='Euro' AND isnull(AdhocAllocationFlag,0)=1

			INSERT INTO ibnr.dbo.Adjustments_Qtr
				(
				Adj_Qtr_SubmitDate, 
				Adj_Qtr_Period, 
				Adj_Qtr_Accident_Year, 
				Adj_Qtr_Reserve_Group, 
				Adj_Qtr_Branch_Code, 
				Adj_Qtr_Gross_IBNR, 
				Adj_Qtr_Ceded_IBNR, 
				Adj_Qtr_Mapping_Key, 
				PolicySource, 
				Region	,
				AdhocAllocationFlag
				)
			SELECT
				GETDATE() as Adj_Qtr_SubmitDate, 
				@Period as Adj_Qtr_Period, 
				T1.[AccidentYear] as Adj_Qtr_Accident_Year, 
				T1.[ReserveGroup] Adj_Qtr_Reserve_Group, 
				NULL as Adj_Qtr_Branch_Code, 
				ISNULL(SUM(cast([GrossUltimate] as float)),0) as Adj_Qtr_Gross_IBNR, 
				ISNULL(SUM(cast([CededUltimate] as FLOAT)),0)  as Adj_Qtr_Ceded_IBNR, 
				NULL as Adj_Qtr_Mapping_Key, 
				'Multiple' as PolicySource, 
				'Euro' as Region	,
				1 as AdhocAllocationFlag
			FROM 
				IBNR.dbo.stg_ADJ_EuroRegion_Non_Cat T1
			WHERE 
				T1.ADJPeriod=@Period 
				AND ISNULL(T1.AdhocAllocationFlag,0)=1
			GROUP BY 
				T1.[ReserveGroup],
				T1.[AccidentYear],
				T1.PolicySource
			order by 
				T1.[ReserveGroup],
				T1.[AccidentYear],
				T1.PolicySource


		END








	SET NOCOUNT OFF
END

						


