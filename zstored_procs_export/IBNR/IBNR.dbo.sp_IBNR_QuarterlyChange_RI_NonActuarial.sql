-- Database: IBNR
-- Schema: dbo
-- Procedure: sp_IBNR_QuarterlyChange_RI_NonActuarial

 

CREATE PROCEDURE   dbo.sp_IBNR_QuarterlyChange_RI_NonActuarial  @Period VARCHAR(10), -- Expects format of 'YYYY0MM' as input
	@LloydsFlag BIT, -- Expects 0 for non lloyds and 1 for lloyds
	@TableOption VARCHAR(50), -- CAT, Non CAT
	@AdhocAllocationFlag SMALLINT = 0 -- 0 handles 2 as well which are forced allocations during the quarter close
AS

 
  
 
  	/*****************************************************************************
	**		Name:	dbo.sp_IBNR_Quarterly_RI_NonActuarial
	**
	**		Date:		Author:						Description:
	**		----------	------------				------------------------------
	**		09/09/2020	Sekhar Mandava				Initial verstion
	           this is Proc is  excuted via dbo.sp_IBNR_Quarterly_RI_NonActuarial
	*******************************************************************************/
       ---- DECLARE @Period VARCHAR(10) ='202006'
	SET NOCOUNT ON
	SET XACT_ABORT ON

	DECLARE @v_process_name VARCHAR(100) , -- sproc/process doing the work
 
	@v_last_processed_audit_key BIGINT ,
	@v_max_audit_key BIGINT ,
	@v_max_external_event_id BIGINT,
 
	@v_process_start_datetime DATETIME , -- run start time
	@v_process_end_datetime DATETIME , -- run end time
	@v_rows_processed BIGINT , -- rows inserted
	@v_data_datetime DATETIME , -- data processed up to
	@v_user_message VARCHAR(8000) ,
	@v_error INT ,
	@v_error_severity INT ,
 
	@v_error_state INT, 
 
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
	BEGIN TRANSACTION
	    
		DECLARE @Prior_Quarter_Date SMALLDATETIME	 
		DECLARE @Reg_Date SMALLDATETIME=CAST(LEFT(@Period,4) as VARCHAR(4)) + '-' +  CAST(RIGHT(@Period,2) as VARCHAR(2)) + '-01'
	
			--Logic below determines the correct prior quarter to later determine the difference when the period does not fall on a quarter.  E.g.  July/August is converted to June
			DECLARE @Prior_Quarter_Period VARCHAR(10)  =DATENAME(year,dateadd(month,-1, DATEADD(quarter,  DATEDIFF(quarter, 0,dateadd(month,1,@Reg_Date) ), 0)) ) + '0' + 
														right('00' + cast(datepart(m, dateadd(month,-1, DATEADD(quarter,  DATEDIFF(quarter, 0,dateadd(month,1,@Reg_Date) ), 0))   ) as varchar),2)
         
														 
SELECT @Prior_Quarter_Date = CAST(LEFT(@Prior_Quarter_Period ,4) as VARCHAR(4)) + '-' +  CAST(RIGHT(@Prior_Quarter_Period ,2) as VARCHAR(2)) + '-01'
SELECT @Prior_Quarter_Date  = IIF(DATEPART(QUARTER,@Prior_Quarter_Date ) IN (1,3),DATEADD(MONTH,-3,@Prior_Quarter_Date ),@Prior_Quarter_Date  )
 
SELECT  @Prior_Quarter_Period  =DATENAME(YEAR,@Prior_Quarter_Date) + '0' +right('00' +cast(DATEPART(MONTH,@Prior_Quarter_Date)as varchar),2) 
  

	
	
	DECLARE @CatOption VARCHAR(1)

	SET @CatOption =	CASE @TableOption
						WHEN 'CAT'
							THEN 'Y'
						WHEN 'NON CAT'
							THEN 'N'
						END

	DECLARE @Period_Prev VARCHAR(10)

 

	SET @Period_Prev =	CASE RIGHT(@Period, 2)
						WHEN '03'
							THEN CAST((CAST(LEFT(@Period, 4) AS INT) - 1) AS CHAR(4)) + '012' -- Prior year since current period is Q1
						WHEN '06'
							THEN CAST((CAST(LEFT(@Period, 4) AS INT) - 1) AS CHAR(4)) + '012' -- Prior year since current period is Q1
						WHEN '09'
							THEN LEFT(@Period, 4) + '006'
						WHEN '12'
							THEN LEFT(@Period, 4) + '006'
						END
					 


	DELETE
	FROM IBNR..IBNR_History_RI_Quarter_Change
	WHERE SunPeriod = @Period
		AND Lloydsflag = @LloydsFlag
		AND CatAllocation = @CatOption
		AND AdhocAllocationFlag = @AdhocAllocationFlag

	IF @AdhocAllocationFlag = 0
	BEGIN
			;

		WITH M
		AS (
			SELECT ActuarialLob,
				M.LloydsFlag,
				M.ReportingOffice,
				ContractNumber,
				TransactionICP,
				Sol2Key,
				OrigCurCode,
				MBU,
				l01,
				L02,
				L03,
				L04,
				L06,
				l07,
				l10,
				GD1,
				RPTCURR1_CD,
				RPTCURR2_CD,
				SUM(GrossIBNRChange) GrossIBNRChange,
				SUM(GrossIBNRChangeOrig) GrossIBNRChangeOrig
			FROM (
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
					WrittenPremUSD,
					UeprUSD,
					EarnPremUSD,
					EarnCededPremUSD,
					PaidLossUSD,
					PaidExpUSD,
					PaidLAEUSD,
					PaidLossCededUSD,
					PaidExpCededUSD,
					PaidLAECededUSD,
					ReserveUSD,
					ReserveExpUSD,
					ReserveCededUSD,
					ReserveExpCededUSD,
					NoClaimRebatePremCreditUSD,
					LossPickPercentage,
					ULAEPercentage,
					IBNR_LossPercentage,
					IBNR_AlaePercentage,
					IBNR_GrossLossChange,
					IBNR_GrossAlaeChange,
					IBNR_CededLossChange,
					IBNR_CededAlaeChange,
					GrossIBNRChange,
					CededIBNRChange,
					Accrued_GrossIBNR,
					Accrued_CededIBNR,
					LossPickPercentageCeded,
					TransactionICP,
					Sol2Key,
					LloydsFlag,
					ContractNumber,
					WrittenPremOrig,
					UeprOrig,
					EarnPremOrig,
					EarnCededPremOrig,
					PaidLossOrig,
					PaidExpOrig,
					PaidLAEOrig,
					PaidLossCededOrig,
					PaidExpCededOrig,
					PaidLAECededOrig,
					ReserveOrig,
					ReserveExpOrig,
					ReserveCededOrig,
					ReserveExpCededOrig,
					NoClaimRebatePremCreditOrig,
					IBNR_GrossLossChangeOrig,
					IBNR_GrossAlaeChangeOrig,
					IBNR_CededLossChangeOrig,
					IBNR_CededAlaeChangeOrig,
					GrossIBNRChangeOrig,
					CededIBNRChangeOrig,
					Accrued_GrossIBNROrig,
					Accrued_CededIBNROrig,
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
				WHERE SunPeriod = @Period
					AND LloydsFlag = @LloydsFlag
					AND IIF(ISNUMERIC(l04) = 1, 'N', 'Y') = @CatOption
				
				UNION ALL
				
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
					- WrittenPremUSD,
					- UeprUSD,
					- EarnPremUSD,
					- EarnCededPremUSD,
					- PaidLossUSD,
					- PaidExpUSD,
					- PaidLAEUSD,
					- PaidLossCededUSD,
					- PaidExpCededUSD,
					- PaidLAECededUSD,
					- ReserveUSD,
					- ReserveExpUSD,
					- ReserveCededUSD,
					- ReserveExpCededUSD,
					- NoClaimRebatePremCreditUSD,
					LossPickPercentage,
					ULAEPercentage,
					IBNR_LossPercentage,
					IBNR_AlaePercentage,
					- IBNR_GrossLossChange,
					- IBNR_GrossAlaeChange,
					- IBNR_CededLossChange,
					- IBNR_CededAlaeChange,
					- GrossIBNRChange,
					- CededIBNRChange,
					- Accrued_GrossIBNR,
					- Accrued_CededIBNR,
					LossPickPercentageCeded,
					TransactionICP,
					Sol2Key,
					LloydsFlag,
					ContractNumber,
					- WrittenPremOrig,
					- UeprOrig,
					- EarnPremOrig,
					- EarnCededPremOrig,
					- PaidLossOrig,
					- PaidExpOrig,
					- PaidLAEOrig,
					- PaidLossCededOrig,
					- PaidExpCededOrig,
					- PaidLAECededOrig,
					- ReserveOrig,
					- ReserveExpOrig,
					- ReserveCededOrig,
					- ReserveExpCededOrig,
					- NoClaimRebatePremCreditOrig,
					- IBNR_GrossLossChangeOrig,
					- IBNR_GrossAlaeChangeOrig,
					- IBNR_CededLossChangeOrig,
					- IBNR_CededAlaeChangeOrig,
					- GrossIBNRChangeOrig,
					- CededIBNRChangeOrig,
					- Accrued_GrossIBNROrig,
					- Accrued_CededIBNROrig,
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
				WHERE SunPeriod = IIF(RIGHT(@Period_Prev, 3) = '012', '-99999', @Period_Prev)
					AND LloydsFlag = @LloydsFlag
					AND IIF(ISNUMERIC(l04) = 1, 'N', 'Y') = @CatOption
				) M
			GROUP BY M.ReportingOffice,
				ActuarialLob,
				LloydsFlag,
				ContractNumber,
				TransactionICP,
				Sol2Key,
				MBU,
				l01,
				L02,
				L03,
				L04,
				L06,
				l07,
				l10,
				GD1,
				RPTCURR1_CD,
				RPTCURR2_CD,
				M.OrigCurCode
			)
		INSERT INTO ibnr.dbo.IBNR_History_RI_Quarter_Change (
			SunPeriod,
			ActuarialLob,
			ReportingOffice,
			Lloydsflag,
			AdhocAllocationFlag,
			CatAllocation,
			ContractNumber,
			TransactionICP,
			Sol2Key,
			OrigCurCode,
			MBU,
			l01,
			L02,
			L03,
			L04,
			L06,
			L07,
			L10,
			GD1,
			RPTCURR1_CD,
			RPTCURR2_CD,
			PriorQuarterIBNR,
			CurrentQuarterIBNR,
			NonActuarialChange,
			QuarterlyChange,
			PriorQuarterIBNROrig,
			CurrentQuarterIBNROrig,
			NonActuarialChangeOrig,
			QuarterlyChangeOrig
			)
		SELECT @Period SunPeriod,
			COALESCE(H.ActuarialLob, HP.ActuarialLob, M.ActuarialLob) ActuarialLob,
			COALESCE(H.ReportingOffice, HP.ReportingOffice, M.ReportingOffice) ReportingOffice,
			COALESCE(H.Lloydsflag, HP.Lloydsflag, M.Lloydsflag) Lloydsflag,
			0 AS AdhocAllocationFlag,
			COALESCE(H.CatAllocation, HP.CatAllocation, IIF(ISNUMERIC(M.l04) = 0, 'Y', 'N')) CatAllocation,
			COALESCE(H.ContractNumber, HP.ContractNumber, M.ContractNumber) ContractNumber,
			COALESCE(H.TransactionICP, HP.TransactionICP, M.TransactionICP) TransactionICP,
			COALESCE(H.Sol2Key, HP.Sol2Key, M.Sol2Key) Sol2Key,
			COALESCE(H.OrigCurCode, HP.OrigCurCode, M.OrigCurCode) OrigCurCode,
			COALESCE(H.MBU, HP.MBU, M.MBU) MBU,
			COALESCE(H.l01, HP.l01, M.l01) l01,
			COALESCE(H.L02, HP.L02, M.L02) L02,
			COALESCE(H.L03, HP.L03, M.L03) L03,
			COALESCE(H.L04, HP.L04, M.L04) L04,
			COALESCE(H.L06, HP.L06, M.L06) L06,
			COALESCE(H.L07, HP.L07, M.L07) L07,
			COALESCE(H.l10, HP.l10, M.l10) l10,
			COALESCE(H.GD1, HP.GD1, M.GD1) GD1,
			COALESCE(H.RPTCURR1_CD, HP.RPTCURR1_CD, M.RPTCURR1_CD) RPTCURR1_CD,
			COALESCE(H.RPTCURR2_CD, HP.RPTCURR2_CD, M.RPTCURR2_CD) RPTCURR2_CD,
			SUM(ISNULL(HP.GrossIBNR, 0)) AS PriorQuarterIBNR,
			SUM(ISNULL(H.GrossIBNR, 0)) AS CurrentQuarterIBNR,
			SUM(ISNULL(M.GrossIBNRChange, 0)) AS NonActuarialChange,
			SUM(ISNULL(H.GrossIBNR, 0) - ISNULL(HP.GrossIBNR, 0) - ISNULL(M.GrossIBNRChange, 0)) AS QuarterlyChange,
			SUM(ISNULL(HP.GrossIBNROrig, 0)) AS PriorQuarterIBNROrig,
			SUM(ISNULL(H.GrossIBNROrig, 0)) AS CurrentQuarterIBNROrig,
			SUM(ISNULL(M.GrossIBNRChangeOrig, 0)) AS NonActuarialChangeOrig,
			SUM(ISNULL(H.GrossIBNROrig, 0) - ISNULL(HP.GrossIBNROrig, 0) - ISNULL(M.GrossIBNRChangeOrig, 0)) AS QuarterlyChangeOrig
		FROM (
			SELECT ActuarialLob,
				Lloydsflag,
				CatAllocation,
				ReportingOffice,
				ContractNumber,
				TransactionICP,
				Sol2Key,
				MBU,
				l01,
				L02,
				L03,
				L04,
				L06,
				l07,
				l10,
				GD1,
				RPTCURR1_CD,
				RPTCURR2_CD,
				OrigCurCode,
				SUM(GrossIBNR) GrossIBNR,
				SUM(GrossIBNROrig) GrossIBNROrig
			FROM IBNR.DBO.IBNR_History_RI_Detail
			WHERE SunPeriod = @Period
				AND AdhocAllocationFlag IN (0, 2)
				AND Lloydsflag = @LloydsFlag
				AND CatAllocation = @CatOption
			GROUP BY ActuarialLob,
				Lloydsflag,
				CatAllocation,
				ReportingOffice,
				ContractNumber,
				TransactionICP,
				Sol2Key,
				MBU,
				l01,
				L02,
				L03,
				L04,
				L06,
				L07,
				l10,
				GD1,
				RPTCURR1_CD,
				RPTCURR2_CD,
				OrigCurCode
			) H
		FULL JOIN (
			SELECT ActuarialLob,
				Lloydsflag,
				CatAllocation,
				ReportingOffice,
				ContractNumber,
				TransactionICP,
				Sol2Key,
				MBU,
				l01,
				L02,
				L03,
				L04,
				L06,
				L07,
				l10,
				GD1,
				RPTCURR1_CD,
				RPTCURR2_CD,
				OrigCurCode,
				SUM(GrossIBNR) GrossIBNR,
				SUM(GrossIBNROrig) GrossIBNROrig
			FROM IBNR..IBNR_History_RI_Detail
			WHERE SunPeriod = @Period_Prev
				AND Lloydsflag = @LloydsFlag
				AND CatAllocation = @CatOption
			GROUP BY ActuarialLob,
				Lloydsflag,
				CatAllocation,
				ReportingOffice,
				ContractNumber,
				TransactionICP,
				Sol2Key,
				MBU,
				l01,
				L02,
				L03,
				L04,
				L06,
				L07,
				l10,
				GD1,
				RPTCURR1_CD,
				RPTCURR2_CD,
				OrigCurCode
			) HP ON ISNULL(H.ActuarialLob, '') = ISNULL(HP.ActuarialLob, '')
			AND ISNULL(H.ReportingOffice, '') = ISNULL(HP.ReportingOffice, '')
			AND ISNULL(H.ContractNumber, '') = ISNULL(HP.ContractNumber, '')
			AND ISNULL(H.TransactionICP, '') = ISNULL(HP.TransactionICP, '')
			AND H.Sol2Key = HP.Sol2Key
			AND ISNULL(H.OrigCurCode, '') = ISNULL(HP.OrigCurCode, '')
			AND ISNULL(H.MBU, '') = ISNULL(HP.MBU, '')
			AND ISNULL(H.l01, '') = ISNULL(HP.l01, '')
			AND ISNULL(H.L02, '') = ISNULL(HP.L02, '')
			AND ISNULL(H.L03, '') = ISNULL(HP.L03, '')
			AND ISNULL(H.L04, '') = ISNULL(HP.L04, '')
			AND ISNULL(H.L06, '') = ISNULL(HP.L06, '')
			AND ISNULL(H.L07, '') = ISNULL(HP.L07, '')
			AND ISNULL(H.l10, '') = ISNULL(HP.l10, '')
			AND ISNULL(H.GD1, '') = ISNULL(HP.GD1, '')
			AND ISNULL(H.RPTCURR1_CD, '') = ISNULL(HP.RPTCURR1_CD, '')
			AND ISNULL(H.RPTCURR2_CD, '') = ISNULL(HP.RPTCURR2_CD, '')
		FULL JOIN M ON COALESCE(H.ActuarialLob, HP.ActuarialLob, '') = ISNULL(M.ActuarialLob, '')
			AND COALESCE(H.ReportingOffice, HP.ReportingOffice, '') = ISNULL(M.ReportingOffice, '')
			AND COALESCE(H.ContractNumber, HP.ContractNumber, '') = ISNULL(M.ContractNumber, '')
			AND COALESCE(H.TransactionICP, HP.TransactionICP, '') = ISNULL(M.TransactionICP, '')
			AND COALESCE(H.Sol2Key, HP.Sol2Key, '') = M.Sol2Key
			AND COALESCE(H.OrigCurCode, HP.OrigCurCode, '') = ISNULL(M.OrigCurCode, '')
			AND COALESCE(H.MBU, HP.MBU, '') = ISNULL(M.MBU, '')
			AND COALESCE(H.l01, HP.l01, '') = ISNULL(M.l01, '')
			AND COALESCE(H.L02, HP.L02, '') = ISNULL(M.L02, '')
			AND COALESCE(H.L03, HP.L03, '') = ISNULL(M.L03, '')
			AND COALESCE(H.L04, HP.L04, '') = ISNULL(M.L04, '')
			AND COALESCE(H.L06, HP.L06, '') = ISNULL(M.L06, '')
			AND COALESCE(H.L07, HP.L07, '') = ISNULL(M.L07, '')
			AND COALESCE(H.l10, HP.l10, '') = ISNULL(M.l10, '')
			AND COALESCE(H.GD1, HP.GD1, '') = ISNULL(M.GD1, '')
			AND COALESCE(H.RPTCURR1_CD, HP.RPTCURR1_CD, '') = ISNULL(M.RPTCURR1_CD, '')
			AND COALESCE(H.RPTCURR2_CD, HP.RPTCURR2_CD, '') = ISNULL(M.RPTCURR2_CD, '')
		GROUP BY COALESCE(H.ActuarialLob, HP.ActuarialLob, M.ActuarialLob),
			COALESCE(H.ReportingOffice, HP.ReportingOffice, M.ReportingOffice),
			COALESCE(H.Lloydsflag, HP.Lloydsflag, M.Lloydsflag),
			COALESCE(H.CatAllocation, HP.CatAllocation, IIF(ISNUMERIC(M.l04) = 0, 'Y', 'N')),
			COALESCE(H.ContractNumber, HP.ContractNumber, M.ContractNumber),
			COALESCE(H.TransactionICP, HP.TransactionICP, M.TransactionICP),
			COALESCE(H.Sol2Key, HP.Sol2Key, M.Sol2Key),
			COALESCE(H.OrigCurCode, HP.OrigCurCode, M.OrigCurCode),
			COALESCE(H.MBU, HP.MBU, M.MBU),
			COALESCE(H.l01, HP.l01, M.l01),
			COALESCE(H.L02, HP.L02, M.L02),
			COALESCE(H.L03, HP.L03, M.L03),
			COALESCE(H.L04, HP.L04, M.L04),
			COALESCE(H.L06, HP.L06, M.L06),
			COALESCE(H.L07, HP.L07, M.L07),
			COALESCE(H.l10, HP.l10, M.l10),
			COALESCE(H.GD1, HP.GD1, M.GD1),
			COALESCE(H.RPTCURR1_CD, HP.RPTCURR1_CD, M.RPTCURR1_CD),
			COALESCE(H.RPTCURR2_CD, HP.RPTCURR2_CD, M.RPTCURR2_CD)

	END
	ELSE IF @AdhocAllocationFlag = 1
	BEGIN

	 
		INSERT INTO IBNR..IBNR_History_RI_Quarter_Change (
			SunPeriod,
			ActuarialLob,
			ReportingOffice,
			Lloydsflag,
			AdhocAllocationFlag,
			CatAllocation,
			ContractNumber,
			TransactionICP,
			Sol2Key,
			OrigCurCode,
			MBU,
			l01,
			L02,
			L03,
			L04,
			L06,
			L07,
			L10,
			GD1,
			RPTCURR1_CD,
			RPTCURR2_CD,
			PriorQuarterIBNR,
			CurrentQuarterIBNR,
			NonActuarialChange,
			QuarterlyChange,
			PriorQuarterIBNROrig,
			CurrentQuarterIBNROrig,
			NonActuarialChangeOrig,
			QuarterlyChangeOrig
			)
		SELECT SunPeriod,
			ActuarialLob,
			ReportingOffice,
			Lloydsflag,
			1 AS AdhocAllocationFlag,
			CatAllocation,
			ContractNumber,
			TransactionICP,
			Sol2Key,
			OrigCurCode,
			MBU,
			l01,
			L02,
			L03,
			L04,
			L06,
			L07,
			L10,
			GD1,
			RPTCURR1_CD,
			RPTCURR2_CD,
			0 PriorQuarterIBNR,
			0 CurrentQuarterIBNR,
			0 NonActuarialChange,
			GrossIBNR,
			0 PriorQuarterIBNROrig,
			0 CurrentQuarterIBNROrig,
			0 NonActuarialChangeOrig,
			GrossIBNROrig
		FROM IBNR..IBNR_History_RI_Detail
		WHERE SunPeriod = @Period
			AND AdhocAllocationFlag = 1
			AND Lloydsflag = @Lloydsflag
			AND CatAllocation = @CatOption

			END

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
	@ps_parameter=@v_process_name
 
		COMMIT TRANSACTION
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
	@ps_parameter=@v_process_name
			EXEC etl.dbo.insert_error_log @process_name = @v_process_name,
			@user_message = @v_user_message, @status = 0,
			@remedy = 'Contact DB-DW'
		SET @v_user_message = @v_user_message + ERROR_MESSAGE() ;
		RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

	END CATCH
