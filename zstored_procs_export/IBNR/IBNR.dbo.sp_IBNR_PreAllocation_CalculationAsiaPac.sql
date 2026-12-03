-- Database: IBNR
-- Schema: dbo
-- Procedure: sp_IBNR_PreAllocation_CalculationAsiaPac


-- exec dbo.sp_IBNR_PreAllocation_CalculationAsiaPac '2021/12','AsiaPac Cat',0
CREATE PROC dbo.sp_IBNR_PreAllocation_CalculationAsiaPac
	@Period VARCHAR(7), -- Expects format of 'YYYY/MM' as input
	@AllocationSource VARCHAR(50),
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
	**		2021-05-13	Gray Eastaugh	Initial verstion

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
	  EXEC IBNR.dbo.sp_AsiaPac_Losses @CurrentDatePeriod
END

-- Initial Setup of Table for QTR Loss/CatLoss
-- should be run at the same time as the IBNR calc so that the claim incurreds are in synch
DECLARE @Period_Start_Month VARCHAR(10)

SELECT @Period_Start_Month=CASE	
							WHEN RIGHT(@CurrentDatePeriod,2) IN ('01','02','03','04','05','06') THEN LEFT(@CurrentDatePeriod,5) + '01'
							WHEN RIGHT(@CurrentDatePeriod,2) IN ('07','08','09','10','11','12') THEN LEFT(@CurrentDatePeriod,5) + '07'
							END 




DECLARE @Current_QTR VARCHAR(10)
SET @Current_QTR=REPLACE(@CurrentDatePeriod,'/','0') -- Convert the period to SunPeriod format

DECLARE @Current_AccidentYear INT
SELECT @Current_AccidentYear=LEFT(@Period,4)


IF @AllocationSource='AsiaPac'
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
				ISNULL(SUM(cast(Main.GrossUltimate as float)),0) - SUM(ISNULL(EdwLoss.GrossReserveRpt1,0))- SUM(ISNULL(EdwLoss.GrossPaidRpt1,0))  as Adj_Qtr_Gross_IBNR ,
				ISNULL(SUM(ISNULL(cast(Main.CededUltimate as FLOAT),0)),0) + SUM(ISNULL(EdwLoss.CededReserveRpt1,0)) + SUM(ISNULL(EdwLoss.CededPaidRpt1,0)) as Adj_Qtr_Ceded_IBNR, 
				'AsiaPac' as Region ,
				0 as AdhocAllocationFlag,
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
						L04,
						Rpt1CurCode,
						SUM(GrossResRpt1) as GrossReserveRpt1,
						SUM(GrossPaidRpt1) as GrossPaidRpt1,
						SUM(CededResRpt1) as CededReserveRpt1,
						SUM(CededPaidRpt1) as CededPaidRpt1
					FROM 
						IBNR.dbo.AsiaPac_Losses_ITD 
					WHERE 
						AllocationSource=@AllocationSource 
							AND SunPeriod=@Current_QTR
					GROUP BY
						SunPeriod, 
						ActuarialLOB, 
						L04,
						Rpt1CurCode
				) EdwLoss ON 
					Main.ActuarialLob=EdwLoss.ActuarialLOB collate database_default AND
					Main.AccidentYear=EdwLoss.L04 AND
					Main.Rpt1CurCode=EdwLoss.Rpt1CurCode 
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
				SUM(ISNULL(GrossResRpt1,0)) as GrossResRpt1,
				SUM(ISNULL(GrossPaidRpt1,0)) as GrossPaidRpt1,
				SUM(ISNULL(CededResRpt1,0)) as CededResRpt1,
				SUM(ISNULL(CededPaidRpt1,0)) as CededPaidRpt1	
			INTO
				#tmpCurrentQTR_Loss_AsiaPac
			FROM	
				IBNR.dbo.AsiaPac_Losses_ITD 
			WHERE
				AllocationSource=@AllocationSource 
				AND L04=@Current_AccidentYear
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
					Main.Rpt1CurCode=T2.Rpt1CurCode collate database_default AND
					Main.ActuarialLob=T2.ActuarialLob collate database_default LEFT OUTER JOIN
				#tmpCurrentQTR_Loss_AsiaPac LossT3 ON
					Main.Rpt1CurCode=LossT3.Rpt1CurCode collate database_default AND
					Main.ActuarialLob=LossT3.ActuarialLob collate database_default 
			GROUP BY
				Main.AccidentYear,
				Main.ActuarialLob,
				ISNULL(Main.Rpt1CurCode,'')
			ORDER BY 3,2
END
IF @AllocationSource='AsiaPac Cat'
BEGIN
			-- Keep a copy of the prior version in case of error and the need to manually recall the data
			INSERT INTO IBNR.dbo.Adjustments_Qtr_AsiaPac_CAT_History
			(
			    InsertedDate,
			    SubmitDate,
			    SunPeriod,
			    ActuarialLob,
			    L04,
			    Rpt1CurCode,
			    GrossUltimate,
			    GrossResRpt1,
			    GrossPaidRpt1,
			    GrossIbnrRpt1,
			    CededUltimate,
			    CededResRpt1,
			    CededPaidRpt1,
			    CededIbnrRpt1,
			    AdhocAllocationFlag
			)
			SELECT 
				GETDATE() AS InsertedDate,
			    SubmitDate,
			    SunPeriod,
			    ActuarialLob,
			    L04,
			    Rpt1CurCode,
			    GrossUltimate,
			    GrossResRpt1,
			    GrossPaidRpt1,
			    GrossIbnrRpt1,
			    CededUltimate,
			    CededResRpt1,
			    CededPaidRpt1,
			    CededIbnrRpt1,
			    AdhocAllocationFlag
			FROM
				IBNR.dbo.Adjustments_Qtr_AsiaPac_CAT WHERE  SunPeriod=REPLACE(@Period,'/','0') 
					AND isnull(AdhocAllocationFlag,0)=0
			
			-- Delete the existing data if it exists before inserting the new calculate data
			DELETE IBNR.dbo.Adjustments_Qtr_AsiaPac_CAT WHERE SunPeriod=REPLACE(@Period,'/','0') and isnull(AdhocAllocationFlag,0)=0

		
			-- Calculate and insert the IBNR for accident years prior to the current 
			INSERT INTO IBNR.dbo.Adjustments_Qtr_AsiaPac_CAT
			(
			    SubmitDate,
			    SunPeriod,
			    ActuarialLob,
			    L04,
			    Rpt1CurCode,
			    GrossUltimate,
			    GrossResRpt1,
			    GrossPaidRpt1,
			    GrossIbnrRpt1,
			    CededUltimate,
			    CededResRpt1,
			    CededPaidRpt1,
			    CededIbnrRpt1,
			    AdhocAllocationFlag
			)
		SELECT 
			    GETDATE() as SubmitDate,
			    REPLACE(@Period,'/','0') SunPeriod,
			    main.ActuarialLob,
			    Main.L04,
			    CASE WHEN ISNULL(Main.Rpt1CurCode,'') IN ('','USD')  THEN 'USD' ELSE Main.Rpt1CurCode END AS Rpt1CurCode,
			    SUM(Main.GrossUltimate) AS GrossUltimate,
				SUM(ISNULL(GrossReserveRpt1,0)) as GrossResRpt1,
				SUM(ISNULL(GrossPaidRpt1,0)) as GrossPaidRpt1,
			    ISNULL(SUM(cast(Main.GrossUltimate as float)),0) - SUM(ISNULL(EdwLoss.GrossReserveRpt1,0))- SUM(ISNULL(EdwLoss.GrossPaidRpt1,0)) AS GrossIbnrRpt1,
			    SUM(Main.CededUltimate) AS CededUltimate,
				SUM(ISNULL(CededReserveRpt1,0)) as CededResRpt1,
				SUM(ISNULL(CededPaidRpt1,0)) as CededPaidRpt1,	
			    ISNULL(SUM(ISNULL(cast(Main.CededUltimate as FLOAT),0)),0) + SUM(ISNULL(EdwLoss.CededReserveRpt1,0)) + SUM(ISNULL(EdwLoss.CededPaidRpt1,0)) AS CededIbnrRpt1,
			    0 AS AdhocAllocationFlag			
			FROM
				IBNR.dbo.stg_ADJ_AsiaPac_CAT  Main LEFT OUTER JOIN
				(	SELECT 
						SunPeriod, 
						ActuarialLOB, 
						L04,
						Rpt1CurCode,
						SUM(GrossResRpt1) as GrossReserveRpt1,
						SUM(GrossPaidRpt1) as GrossPaidRpt1,
						SUM(CededResRpt1) as CededReserveRpt1,
						SUM(CededPaidRpt1) as CededPaidRpt1
					FROM 
						IBNR.dbo.AsiaPac_Losses_ITD 
					WHERE 
						AllocationSource=@AllocationSource 
							AND SunPeriod=@Current_QTR
					GROUP BY
						SunPeriod, 
						ActuarialLOB, 
						L04,
						Rpt1CurCode
				) EdwLoss ON 
					Main.ActuarialLob=EdwLoss.ActuarialLOB collate database_default AND
					Main.L04=EdwLoss.L04 AND
					Main.Rpt1CurCode=EdwLoss.Rpt1CurCode 
			WHERE
				Main.ADJPeriod=@Period 
				AND LEFT(Main.L04,4)<>@Current_AccidentYear
				AND ISNULL(Main.AdhocAllocationFlag,0)=0
			GROUP BY 
				Main.ActuarialLob,
				Main.L04,
				Main.Rpt1CurCode
			order by 
				Main.ActuarialLob,
				Main.L04,
				Main.Rpt1CurCode



			-- Begining of the current accident year IBNR calcualtion
			-- Get the losses for the current accident year
			SELECT
				ActuarialLOB,
				L04,
				CASE WHEN ISNULL(Rpt1CurCode,'') IN ('','USD')  THEN 'USD' ELSE Rpt1CurCode END  AS Rpt1CurCode,
				SUM(ISNULL(GrossResRpt1,0)) as GrossResRpt1,
				SUM(ISNULL(GrossPaidRpt1,0)) as GrossPaidRpt1,
				SUM(ISNULL(CededResRpt1,0)) as CededResRpt1,
				SUM(ISNULL(CededPaidRpt1,0)) as CededPaidRpt1	
			INTO
				#tmpCurrentQTR_Loss_AsiaPacCat
			FROM	
				IBNR.dbo.AsiaPac_Losses_ITD 
			WHERE
				AllocationSource=@AllocationSource 
				AND LEFT(L04,4)=@Current_AccidentYear
				 AND SunPeriod=@Current_QTR
			GROUP BY 
				ActuarialLOB,
				CASE WHEN ISNULL(Rpt1CurCode,'') IN ('','USD')  THEN 'USD' ELSE Rpt1CurCode END,
				L04
			ORDER BY
				1,2

				
			-- Get the prior quater changes
			SELECT
				ActuarialLob,
				L04,
				CASE WHEN ISNULL(Rpt1CurCode,'') IN ('','USD')  THEN 'USD' ELSE Rpt1CurCode END  AS Rpt1CurCode,
				ISNULL(SUM(CASE WHEN ISNULL(Rpt1CurCode,'') IN ('','USD') THEN GrossIBNRQtrChange ELSE GrossIBNRQtrChangeRpt1 END),0) as GrossChange_PreviousQTR,
				ISNULL(SUM(CASE WHEN ISNULL(Rpt1CurCode,'') IN ('','USD') THEN CededIBNRQtrChange ELSE CededIBNRQtrChangeRpt1 END),0) as CededChange_PreviousQTR
			INTO
				#tmpPreviousQTR_Changes_AsiaPacCat
			FROM
				IBNR.dbo.IBNR_History_Direct_Changes  
			WHERE
				SunPeriod<@Current_QTR AND LEFT(L04,4)=@Current_AccidentYear
				AND AllocationSource=@AllocationSource
			GROUP BY 
				ActuarialLOB ,
				CASE WHEN ISNULL(Rpt1CurCode,'') IN ('','USD')  THEN 'USD' ELSE Rpt1CurCode END,
				L04
					


			INSERT INTO IBNR.dbo.Adjustments_Qtr_AsiaPac_CAT
			(
			    SubmitDate,
			    SunPeriod,
			    ActuarialLob,
			    L04,
			    Rpt1CurCode,
			    GrossUltimate,
			    GrossResRpt1,
			    GrossPaidRpt1,
			    GrossIbnrRpt1,
			    CededUltimate,
			    CededResRpt1,
			    CededPaidRpt1,
			    CededIbnrRpt1,
			    AdhocAllocationFlag
			)
		SELECT 
			    GETDATE() as SubmitDate,
			    REPLACE(@Period,'/','0') SunPeriod,
			    main.ActuarialLob,
			    Main.L04,
			    CASE WHEN ISNULL(Main.Rpt1CurCode,'') IN ('','USD')  THEN 'USD' ELSE Main.Rpt1CurCode END AS Rpt1CurCode,
			    SUM(Main.GrossUltimate) AS GrossUltimate,
				SUM(ISNULL(loss.GrossResRpt1,0)) as GrossResRpt1,
				SUM(ISNULL(loss.GrossPaidRpt1,0)) as GrossPaidRpt1,
			    ISNULL(SUM(cast(Main.GrossUltimate as float)),0) - SUM(ISNULL(loss.GrossResRpt1,0))- SUM(ISNULL(loss.GrossPaidRpt1,0)) AS GrossIbnrRpt1,
			    SUM(Main.CededUltimate) AS CededUltimate,
				SUM(ISNULL(loss.CededResRpt1,0)) as CededResRpt1,
				SUM(ISNULL(loss.CededPaidRpt1,0)) as CededPaidRpt1,	
			    ISNULL(SUM(ISNULL(cast(Main.CededUltimate as FLOAT),0)),0) + SUM(ISNULL(loss.CededResRpt1,0)) + SUM(ISNULL(loss.CededResRpt1,0)) AS CededIbnrRpt1,
			    0 AS AdhocAllocationFlag			
			FROM
				(SELECT * FROM IBNR.dbo.stg_ADJ_AsiaPac_CAT WHERE  ADJPeriod=@Period AND LEFT(L04,4)=@Current_AccidentYear
							AND ISNULL(AdhocAllocationFlag,0)=0 
				 ) Main LEFT OUTER JOIN
				#tmpPreviousQTR_Changes_AsiaPacCat PrevQtrChg ON
					Main.Rpt1CurCode=PrevQtrChg.Rpt1CurCode collate database_default AND
					Main.ActuarialLob=PrevQtrChg.ActuarialLob collate database_default AND
					Main.L04=PrevQtrChg.L04 collate database_default LEFT OUTER JOIN
				#tmpCurrentQTR_Loss_AsiaPacCat Loss ON
					Main.Rpt1CurCode=Loss.Rpt1CurCode collate database_default AND
					Main.ActuarialLob=Loss.ActuarialLob collate database_default AND
					Main.L04=Loss.L04 collate database_default 
			GROUP BY
				Main.L04,
				Main.ActuarialLob,
				CASE WHEN ISNULL(Main.Rpt1CurCode,'') IN ('','USD')  THEN 'USD' ELSE Main.Rpt1CurCode END
			ORDER BY 3,4,5
END



END 

						


