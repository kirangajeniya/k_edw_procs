-- Database: IBNR
-- Schema: dbo
-- Procedure: sp_IBNR_Quarterly_RI_NonActuarial

 

CREATE PROCEDURE   dbo.sp_IBNR_Quarterly_RI_NonActuarial  @Period VARCHAR(10)  

AS  
  
  	/*****************************************************************************
	**		Name:	dbo.sp_IBNR_Quarterly_RI_NonActuarial
	**
	**		Date:		Author:						Description:
	**		----------	------------				------------------------------
	**		09/09/2020	Sekhar Mandava				Initial verstion
	           this is Proc is created for  process the Qrlty IBNR RI for Period 3 and 9  for Non Actuarials
			   dbo.sp_IBNR_QuarterlyChange_RI_NonActuarial Proc will run After Qtrly process to load QuarterlyChange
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
  

 
 ;WITH   IBNR_qtrly AS(
SELECT SunPeriod, ActuarialLob, ContractNumber, TransactionInsurerCode,
 TransactionBranchCode, ReportingOffice, Sun_T2_Code, AccidentYear, YearOfAccount,
  TransactionICP, TransactionASLOB, OnShoreFlag, T9_PropCasualtyFlag, CatCode, Lloydsflag,
   WrittenPremUSD, UeprUSD, EarnedPremUSD, WrittenCededPremUSD, UeprCededUSD, EarnedCededPremUSD, 
   NoClaimRebatePremCreditUSD, EarnGroupTotal, EarnCededGroupTotal, GrossIBNR, CededIBNR, 
  --- GrossAllocationPercent,    CededAllocationPercent, GrossIBNRGroupTotal, CededIBNRGroupTotal, 
   Sol2Key, CatAllocation, PolicySource, AdhocAllocationFlag,
	 lob_name, OrigCurCode, WrittenPremOrig, UeprOrig, EarnedPremOrig,
	 --- WrittenCededPremOrig, UeprCededOrig, EarnedCededPremOrig, 
	 NoClaimRebatePremCreditOrig, LossPaidUSD, LAEUSD, OSLOSSUSD, OSLOSSEXPUSD, LossPaidOrig, LAEOrig, OSLOSSOrig, OSLOSSEXPOrig,
	  CalculatedLossPick, GrossIBNROrig, CededIBNROrig, MBU, L01, L02, L03, L04, L05, L06, L07, L08, L09, L10, GD1, RPTCURR1_CD,
	   RPTCURR2_CD 
	     
FROM dbo.IBNR_History_RI_Detail
WHERE SunPeriod =@Prior_Quarter_Period)

 , IBNR_Montly AS 
(SELECT  SunPeriod,ActuarialLOB,ContractNumber,TransactionInsurerCode,TransactionBranchCode,ReportingOffice,Sun_T2_Code
,AccidentYear,YearOfAccount,TransactionICP,TransactionASLOB,OnShoreFlag,T9_PropCasualtyFlag,CatCode,LloydsFlag,
WrittenPremUSD,UeprUSD,EarnPremUSD,NULL AS WrittenCededPremUSD,NULL AS  UeprCededUSD,EarnCededPremUSD,
NoClaimRebatePremCreditUSD,NULL AS EarnGroupTotal ,NULL AS EarnCededGroupTotal ,GrossIBNRChange,CededIBNRChange,Sol2Key,IIF(ISNUMERIC(l04) = 1, 'N', 'Y') AS CatAllocation, PolicySource,0 AS AdhocAllocationFlag,NULL AS LOB,OrigCurCode,WrittenPremOrig,UeprOrig
,EarnPremOrig,NoClaimRebatePremCreditOrig,PaidLossUSD,PaidLAEUSD,NULL AS OSLOSSUSD ,PaidExpUSD,PaidLossOrig,PaidLAEOrig,NULL AS OSLOSSORG,PaidExpOrig,
LossPickPercentage,GrossIBNRChangeOrig,CededIBNRChangeOrig,mbu,L01, L02, L03, L04, L05, L06, L07, L08, L09, L10,GD1,RPTCURR1_CD,RPTCURR2_CD
 

 FROM dbo.IBNR_WorkTable_Monthly_Final_RI  WHERE SunPeriod =@Period 

 
  UNION 
 SELECT  SunPeriod,ActuarialLOB,ContractNumber,TransactionInsurerCode,TransactionBranchCode,ReportingOffice,Sun_T2_Code
,AccidentYear,YearOfAccount,TransactionICP,TransactionASLOB,OnShoreFlag,T9_PropCasualtyFlag,CatCode,LloydsFlag,
- WrittenPremUSD WrittenPremUSD,-UeprUSD UeprUSD,-EarnPremUSD EarnPremUSD,NULL AS WrittenCededPremUSD,NULL AS  UeprCededUSD,EarnCededPremUSD,
NoClaimRebatePremCreditUSD,NULL AS EarnGroupTotal ,NULL AS EarnCededGroupTotal ,GrossIBNRChange * -1 AS GrossIBNRChange ,CededIBNRChange * -1 AS CededIBNRChange  ,Sol2Key,IIF(ISNUMERIC(l04) = 1, 'N', 'Y') AS CatAllocation, PolicySource,0 AS AdhocAllocationFlag,NULL AS LOB,OrigCurCode,WrittenPremOrig,UeprOrig
,EarnPremOrig,NoClaimRebatePremCreditOrig,-PaidLossUSD PaidLossUSD,-PaidLAEUSD PaidLAEUSD,NULL AS OSLOSSUSD ,-PaidExpUSD PaidExpUSD,-PaidLossOrig PaidLossOrig,-PaidLAEOrig PaidLAEOrig,NULL AS OSLOSSORG,PaidExpOrig,
-LossPickPercentage LossPickPercentage ,GrossIBNRChangeOrig *  -1 AS GrossIBNRChangeOrig ,CededIBNRChangeOrig * -1 CededIBNRChangeOrig,mbu,L01, L02, L03, L04, L05, L06, L07, L08, L09, L10,GD1,RPTCURR1_CD,RPTCURR2_CD
 

 FROM ibnr.dbo.IBNR_WorkTable_Monthly_Final_RI  WHERE SunPeriod = IIF(RIGHT(@Prior_Quarter_Period , 3) = '012', '-99999', @Prior_Quarter_Period )  


 )
  
 SELECT * INTO #IBNR_qtrly FROM (
 SELECT * FROM IBNR_qtrly 
 UNION 
  SELECT  IBNR_Montly.SunPeriod  COLLATE   Latin1_General_CI_AI , IBNR_Montly.ActuarialLOB  COLLATE   Latin1_General_CI_AI , IBNR_Montly.ContractNumber  COLLATE   Latin1_General_CI_AI , IBNR_Montly.TransactionInsurerCode  COLLATE   Latin1_General_CI_AI , IBNR_Montly.TransactionBranchCode  COLLATE   Latin1_General_CI_AI , IBNR_Montly.ReportingOffice  COLLATE   Latin1_General_CI_AI , IBNR_Montly.Sun_T2_Code  COLLATE   Latin1_General_CI_AI , IBNR_Montly.AccidentYear  COLLATE   Latin1_General_CI_AI , IBNR_Montly.YearOfAccount   , IBNR_Montly.TransactionICP   , IBNR_Montly.TransactionASLOB  COLLATE   Latin1_General_CI_AI , IBNR_Montly.OnShoreFlag  COLLATE   Latin1_General_CI_AI , IBNR_Montly.T9_PropCasualtyFlag  COLLATE   Latin1_General_CI_AI , IBNR_Montly.CatCode  COLLATE   Latin1_General_CI_AI , IBNR_Montly.LloydsFlag  COLLATE   Latin1_General_CI_AI , IBNR_Montly.WrittenPremUSD  , IBNR_Montly.UeprUSD   , IBNR_Montly.EarnPremUSD   ,
   IBNR_Montly.WrittenCededPremUSD  , IBNR_Montly.UeprCededUSD   , IBNR_Montly.EarnCededPremUSD   , IBNR_Montly.NoClaimRebatePremCreditUSD   , IBNR_Montly.EarnGroupTotal   , IBNR_Montly.EarnCededGroupTotal ,  
    IBNR_Montly.GrossIBNRChange   , IBNR_Montly.CededIBNRChange  , IBNR_Montly.Sol2Key   , IBNR_Montly.CatAllocation   , IBNR_Montly.PolicySource  COLLATE   Latin1_General_CI_AI , IBNR_Montly.AdhocAllocationFlag   , IBNR_Montly.LOB  , IBNR_Montly.OrigCurCode  COLLATE   Latin1_General_CI_AI ,
	 IBNR_Montly.WrittenPremOrig   , IBNR_Montly.UeprOrig   , IBNR_Montly.EarnPremOrig   , IBNR_Montly.NoClaimRebatePremCreditOrig  , IBNR_Montly.PaidLossUSD   , IBNR_Montly.PaidLAEUSD   , IBNR_Montly.OSLOSSUSD   , IBNR_Montly.PaidExpUSD   , IBNR_Montly.PaidLossOrig   , IBNR_Montly.PaidLAEOrig   , IBNR_Montly.OSLOSSORG   , IBNR_Montly.PaidExpOrig   , IBNR_Montly.LossPickPercentage  , IBNR_Montly.GrossIBNRChangeOrig   , IBNR_Montly.CededIBNRChangeOrig  , IBNR_Montly.MBU  COLLATE   Latin1_General_CI_AI , IBNR_Montly.L01  COLLATE   Latin1_General_CI_AI , IBNR_Montly.L02  COLLATE   Latin1_General_CI_AI , IBNR_Montly.L03  COLLATE   Latin1_General_CI_AI , IBNR_Montly.L04  COLLATE   Latin1_General_CI_AI , IBNR_Montly.L05  COLLATE   Latin1_General_CI_AI , IBNR_Montly.L06  COLLATE   Latin1_General_CI_AI , IBNR_Montly.L07  COLLATE   Latin1_General_CI_AI , IBNR_Montly.L08  COLLATE   Latin1_General_CI_AI , IBNR_Montly.L09  COLLATE   Latin1_General_CI_AI , IBNR_Montly.L10  COLLATE   Latin1_General_CI_AI , IBNR_Montly.GD1  COLLATE   Latin1_General_CI_AI , IBNR_Montly.RPTCURR1_CD  COLLATE   Latin1_General_CI_AI , IBNR_Montly.RPTCURR2_CD COLLATE   Latin1_General_CI_AI FROM IBNR_Montly AS IBNR_Montly
	 ) X
SELECT  SunPeriod,
ActuarialLob,
ContractNumber, 
TransactionInsurerCode,
TransactionBranchCode,
ReportingOffice,
Sun_T2_Code,
AccidentYear,
YearOfAccount,
TransactionICP,
TransactionASLOB,
OnShoreFlag,
T9_PropCasualtyFlag,
CatCode,
Lloydsflag,
SUM(ISNULL(WrittenPremUSD,0)) WrittenPremUSD,
SUM(ISNULL(UeprUSD,0)) UeprUSD, 
SUM(ISNULL(EarnedPremUSD,0)) EarnedPremUSD,
SUM(ISNULL(WrittenCededPremUSD,0)) WrittenCededPremUSD,
SUM(ISNULL(UeprCededUSD,0)) UeprCededUSD,
SUM(ISNULL(EarnedCededPremUSD,0)) EarnedCededPremUSD,
SUM(ISNULL(NoClaimRebatePremCreditUSD,0)) NoClaimRebatePremCreditUSD,
SUM(ISNULL(EarnGroupTotal,0)) EarnGroupTotal,
SUM(ISNULL(EarnCededGroupTotal,0)) EarnCededGroupTotal,
SUM(ISNULL(GrossIBNR,0)) GrossIBNR,
SUM(ISNULL(CededIBNR,0)) CededIBNR, 
Sol2Key,
CatAllocation,
PolicySource,
AdhocAllocationFlag,
lob_name, 
OrigCurCode,
SUM(ISNULL(WrittenPremOrig,0)) WrittenPremOrig, 
SUM(ISNULL(UeprOrig,0)) UeprOrig, 
SUM(ISNULL(EarnedPremOrig,0)) EarnedPremOrig, 
SUM(ISNULL(NoClaimRebatePremCreditOrig,0))NoClaimRebatePremCreditOrig ,  
SUM(ISNULL(LossPaidUSD,0)) LossPaidUSD, 
SUM(ISNULL(LAEUSD,0)) LAEUSD, 
SUM(ISNULL(OSLOSSUSD,0)) OSLOSSUSD,  
SUM(ISNULL(OSLOSSEXPUSD,0)) OSLOSSEXPUSD, 
SUM(ISNULL(LossPaidOrig,0)) LossPaidOrig,  
SUM(ISNULL(LAEOrig,0))LAEOrig,  
SUM(ISNULL(OSLOSSOrig,0))OSLOSSOrig, 
SUM(ISNULL(OSLOSSEXPOrig,0)) OSLOSSEXPOrig, 
SUM(ISNULL(CalculatedLossPick,0)) CalculatedLossPick, 
SUM(ISNULL(GrossIBNROrig,0)) GrossIBNROrig, 
SUM(ISNULL(CededIBNROrig,0)) CededIBNROrig, 
MBU, L01, L02, L03, L04, L05, L06, L07, L08, L09, L10, GD1, RPTCURR1_CD, RPTCURR2_CD
INTO #IBNR_qtrly_agg
FROM #IBNR_qtrly
GROUP BY 
SunPeriod,
ActuarialLob,
ContractNumber, 
TransactionInsurerCode,
TransactionBranchCode,
ReportingOffice,
Sun_T2_Code,
AccidentYear,
YearOfAccount,
TransactionICP,
TransactionASLOB,
OnShoreFlag,
T9_PropCasualtyFlag,
CatCode,
Lloydsflag,
Sol2Key,
CatAllocation,
PolicySource,
AdhocAllocationFlag,
lob_name, 
OrigCurCode,
MBU, L01, L02, L03, L04, L05, L06, L07, L08, L09, L10, GD1, RPTCURR1_CD, RPTCURR2_CD
 
 UPDATE  #IBNR_qtrly_agg SET SunPeriod =@Period
 DELETE #IBNR_qtrly_agg   WHERE ReportingOffice ='FIRV'
DELETE FROM ibnr.dbo.IBNR_History_RI_Detail WHERE SunPeriod =@Period
INSERT INTO   ibnr.dbo.IBNR_History_RI_Detail
(SunPeriod, ActuarialLob, ContractNumber, TransactionInsurerCode, TransactionBranchCode, ReportingOffice, Sun_T2_Code, AccidentYear, YearOfAccount, TransactionICP, TransactionASLOB, OnShoreFlag, T9_PropCasualtyFlag, CatCode, Lloydsflag,
 WrittenPremUSD, UeprUSD, EarnedPremUSD, WrittenCededPremUSD, UeprCededUSD, EarnedCededPremUSD, NoClaimRebatePremCreditUSD,
  EarnGroupTotal, EarnCededGroupTotal, GrossIBNR, CededIBNR, 
  
  ---GrossAllocationPercent, CededAllocationPercent, GrossIBNRGroupTotal, CededIBNRGroupTotal,
   Sol2Key, CatAllocation, PolicySource, AdhocAllocationFlag, lob_name, OrigCurCode, WrittenPremOrig, UeprOrig, EarnedPremOrig,
   -- WrittenCededPremOrig, UeprCededOrig, EarnedCededPremOrig, 
   NoClaimRebatePremCreditOrig, LossPaidUSD, LAEUSD, OSLOSSUSD, OSLOSSEXPUSD, LossPaidOrig, LAEOrig, OSLOSSOrig, OSLOSSEXPOrig, CalculatedLossPick,
    GrossIBNROrig, CededIBNROrig, MBU, L01, L02, L03, L04, L05, L06, L07, L08, L09, L10, GD1, RPTCURR1_CD, RPTCURR2_CD
	--- QuarterlyChangeIBNRGroupTotal, QuarterlyChange, QuarterlyChangeOrig, PaidCaseGroupTotal
	)
  
SELECT * FROM #IBNR_qtrly_agg WHERE ActuarialLob <> 'Uncoded'
 DROP  TABLE  #IBNR_qtrly_agg 
 DROP TABLE  #IBNR_qtrly
  


  EXEC dbo.sp_IBNR_QuarterlyChange_RI_NonActuarial @Period=@Period, -- varchar(7)
    @LloydsFlag=1, -- bit
    @TableOption='Cat', -- varchar(50)
    @AdhocAllocationFlag=0 -- smallint
EXEC dbo.sp_IBNR_QuarterlyChange_RI_NonActuarial @Period=@Period, -- varchar(7)
    @LloydsFlag=1, -- bit
    @TableOption='NON CAT', -- varchar(50)
    @AdhocAllocationFlag=0 -- smallint


	EXEC dbo.sp_IBNR_QuarterlyChange_RI_NonActuarial @Period=@Period, -- varchar(7)
    @LloydsFlag=0, -- bit
    @TableOption='Cat', -- varchar(50)
    @AdhocAllocationFlag=0 -- smallint
EXEC dbo.sp_IBNR_QuarterlyChange_RI_NonActuarial @Period=@Period, -- varchar(7)
    @LloydsFlag=0, -- bit
    @TableOption='NON CAT', -- varchar(50)
    @AdhocAllocationFlag=0 -- smallint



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
