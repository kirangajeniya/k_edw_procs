-- Database: Accounting
-- Schema: dbo
-- Procedure: usp_Process_ICPMonthlySP_v6

 
 
 CREATE  PROCEDURE   [dbo].[usp_Process_ICPMonthlySP_v6] @Period VARCHAR(7),@SrcSystem VARCHAR(25) AS 
BEGIN TRY
	
	-- Storage area for error messages
	DECLARE @vsPrintMessage varchar(255)

	--	Get rid of performance killing displays
    SET		nocount ON

	-- Make sure Period is set, if not throw an error
	IF @Period is null or @Period = ' ' 
		BEGIN
			SET @vsPrintMessage = 'SrcSystem Parameter Not Set Correctly '  
			EXEC ETL.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
		END
		IF @SrcSystem is null or @SrcSystem= ' ' 
		BEGIN
			SET @vsPrintMessage = 'SrcSystem Parameter Not Set Correctly '  
			EXEC ETL.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
		END
	ELSE
	BEGIN			

		EXECUTE usp_Get_ICP_Premium_ByPeriod_v6 @Period,@SrcSystem 		
		EXECUTE usp_Get_ICP_Commission_ByPeriod_v6	 @Period ,@SrcSystem		
		EXECUTE usp_Get_ICP_UEPR_ByPeriod_v6	@Period ,@SrcSystem		
		EXECUTE usp_Get_ICP_DAC_ByPeriod_v6 @Period ,@SrcSystem			
		EXECUTE usp_Get_ICP_Losses_Paid_ByPeriod_v6	 @Period ,@SrcSystem		
		EXECUTE usp_Get_ICP_IBNR_Monthly_Dragon_ByPeriod_v6	 @Period ,@SrcSystem		
		EXECUTE usp_Get_ICP_CaseReserves_LAE_ByPeriod_v6	@Period ,@SrcSystem					
		EXECUTE usp_Get_ICP_FET_ByPeriod_v6	@Period ,@SrcSystem		


		--- Delete ASGAHO data for BDA and Non BDA
		 DELETE dbo.SubLedger_V6 WHERE Period=@Period AND GD9 IN ('ASG','AHO') AND SourceSystem =@SrcSystem 
	     DELETE dbo.SubLedger_V6 WHERE Period=@Period AND L_01 IN ('ASG','AHO') AND SourceSystem =@SrcSystem 
		SET		nocount OFF
		
	END    
END TRY
 
BEGIN CATCH
	EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
END CATCH




