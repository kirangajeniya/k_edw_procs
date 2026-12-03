-- Database: ETL
-- Schema: Procede
-- Procedure: usp_Get_InwardEarnedPremium_ErrData


CREATE Procedure Procede.usp_Get_InwardEarnedPremium_ErrData
	(
		@strSource Varchar(10),	
		@strPeriod Int,	
		@dtErrRiskIDs as Varchar(8000)
	)
AS
/*
*************************************************************************************************
* Database Name: ETL
* Procedure Name: Procede.usp_Get_InwardEarnedPremium_ErrData
* Description: Gets the EDW Data for Inward Premiums
* Input Parameters:	@strSource,@strPeriod,@dtErrRiskIDs
* Output Parameters: None. Returns a Data Resultset

Execution:
	Exec Procede.usp_Get_InwardEarnedPremium_ErrData @strSource='DRAGON',@strPeriod=?,@dtErrRiskIDs=?
	
* Version History:
* -----------------------------------------------------------------------------------------------------------
* Date		Name				Version			Comments
* -----------------------------------------------------------------------------------------------------------
* 04/05/11	Vikram Bade			1.00			Initial Script Development Derived from Procede.usp_Get_InwardPremium_Data
* 08/12/11	Vikram Bade			1.01			Used the table LOOKUP_POLICY_EO_HISTORICAL instead of LOOKUP_POLICY_EO_HISTORICAL_OLD
* 11/15/11	Vikram Bade			1.02			Made Transaction Source Upper Case to be consistent.
* 01/23/12	Vikram Bade			1.03			Applied Filter to DRagon Query to only get C1PY Data
* 02/21/12	Vikram Bade			2.00			Formatted the Stored Procedure as per Procedure Coding Standards		
* -----------------------------------------------------------------------------------------------------------
*/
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

			If @strSource = 'DRAGON'
			Begin
							Select 
									TransactionInsurerCode Inward_Risk_Corp_Paper
									,Convert(Varchar(24),[Policy Number]) Inward_Risk_ID
									,Convert(Numeric(8,0),Convert(Varchar(15),[Inception Date],112)) Inward_Risk_Effective_Date
									,Convert(Numeric(8,0),Convert(Varchar(15),[Expiry Date],112)) Inward_Risk_Expiry_Date
									,YEAR([Inception Date]) Inward_Risk_Year
									,[Product Department Code] Earnings_Product_Line_Code
									,isNUll(
									CASE
									WHEN LOB_CD = 'Not classified at this level' THEN '-9999'
									Else LOB_CD
									End,'NOMAP') Earnings_Coverage_Line_Code
										,Convert(Varchar(50),UPPER(isNUll(Replace(DRG_COVERAGE,'&',''),'NOMAP')))  Earnings_Coverage_Sub_Line_Code
										,OriginalCurrencyCode Earnings_Currency_Code
										,Convert(Varchar(50),RiskLocationState) Earnings_Risk_Location_State
										,[Assured State] Earnings_ASSRD_Location_State
										,'UPR' Transaction_Code
										,UPPER(PolicySource) Tarnsaction_Source
									,Sum([Premium (Original)]) Gross_Premium
										,Sum([Earned Premium (Original)]) Earned_Premium
									,(Sum([Premium (Original)]) - Sum([Earned Premium (Original)])) UnEarned_Premium
									,Replace(AccountingPeriod,'/','') Acc_Period
							From EARNINGS.dbo.TBL_EP_GP EPGP
							Where 
								PolicySource = 'Dragon'
								And Replace(AccountingPeriod,'/','') <  @strPeriod
								And [Policy Number] In (Select Items Collate Latin1_General_CI_AI From Procede.Split(@dtErrRiskIDs,','))
								And
									isNUll(
										CASE
											WHEN LOB_CD = 'Not classified at this level' THEN '-9999'
											Else LOB_CD
											End,'NOMAP'
										  ) IN ('C1PYFV','C1PYDB') 	-- Only pick data for certain products	
							Group by 	
								TransactionInsurerCode 
								,[Policy Number] 
								,[Inception Date] 
									,[Expiry Date]
								,[Product Department Code] 
								,LOB_CD 
								,DRG_COVERAGE
								,OriginalCurrencyCode
								,RiskLocationState
								,CededPolicyNumber
								,PolicySource
								,[Assured State]
								,Replace(AccountingPeriod,'/','')
							Having  (Sum([Premium (Original)]) - Sum([Earned Premium (Original)])) != 0
			    
			End							  
			Else If @strSource = 'Genius'
			Begin
							Select 
									TransactionInsurerCode Inward_Risk_Corp_Paper
									,Convert(Varchar(24),[Policy Number]) Inward_Risk_ID
									,Convert(Numeric(8,0),Convert(Varchar(15),[Inception Date],112)) Inward_Risk_Effective_Date
									,Convert(Numeric(8,0),Convert(Varchar(15),[Expiry Date],112)) Inward_Risk_Expiry_Date
									,YEAR([Inception Date]) Inward_Risk_Year
									,rTrim(Case
										When LKP_HIST.PolicyNumber is NOT NULL And  [Product Department Code] = 'C2E' Then 'C2'
										Else [Product Department Code] 
									End) Earnings_Product_Line_Code
									,isNUll(
									CASE
									WHEN LOB_CD = 'Not classified at this level' THEN '-9999'
									Else LOB_CD
									End,'NOMAP') Earnings_Coverage_Line_Code
											,Convert(Varchar(50),UPPER(isNUll(Replace(DRG_COVERAGE,'&',''),'NOMAP')))  Earnings_Coverage_Sub_Line_Code
										,OriginalCurrencyCode Earnings_Currency_Code
										,Convert(Varchar(50),RiskLocationState) Earnings_Risk_Location_State
										,[Assured State] Earnings_ASSRD_Location_State
										,'UPR' Transaction_Code
										,UPPER(PolicySource) Tarnsaction_Source
										,Sum([Premium (Original)]) Gross_Premium
										,Sum([Earned Premium (Original)]) Earned_Premium
									,(Sum([Premium (Original)]) - Sum([Earned Premium (Original)])) UnEarned_Premium
									,Replace(AccountingPeriod,'/','') Acc_Period
						From EARNINGS.dbo.TBL_EP_GP EPGP
								Left Outer Join EDW_PREPROD.dbo.LOOKUP_POLICY_EO_HISTORICAL LKP_HIST -- For certain Policies, the Prod Dept was updated which is not reflected in EDW.
									on LKP_HIST.PolicyNumber = EPGP.[Policy Number] Collate SQL_Latin1_General_CP1_CI_AS
						Where 
								PolicySource = 'Genius'
								And Replace(AccountingPeriod,'/','') <  @strPeriod
								And [Policy Number] In (Select Items Collate Latin1_General_CI_AI From Procede.Split(@dtErrRiskIDs,','))
						Group by 	
							TransactionInsurerCode 
							,[Policy Number] 
							,LKP_HIST.PolicyNumber
							,[Inception Date] 
							,[Expiry Date]
							,[Product Department Code] 
							,LOB_CD 
							,DRG_COVERAGE
							,OriginalCurrencyCode
							,RiskLocationState
							,CededPolicyNumber
							,PolicySource
							,[Assured State]
							,Replace(AccountingPeriod,'/','')
						Having  (Sum([Premium (Original)]) - Sum([Earned Premium (Original)])) != 0
			End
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
