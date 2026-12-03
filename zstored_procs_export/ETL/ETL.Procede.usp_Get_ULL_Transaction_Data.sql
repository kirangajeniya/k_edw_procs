-- Database: ETL
-- Schema: Procede
-- Procedure: usp_Get_ULL_Transaction_Data


CREATE Procedure Procede.usp_Get_ULL_Transaction_Data
	(
		@dtEDWEndDate DateTime
	)
AS
/*
*************************************************************************************************
* Database Name: ETL
* Procedure Name: Procede.usp_Get_ULL_Transaction_Data
* Description: Generates ULL Data for Casuality Claims ONLY
* Input Parameters:	@dtEDWEndDate
* Output Parameters: None. Returns a Data Resultset

Execution:
	Exec Procede.usp_Get_ULL_Transaction_Data @dtEDWEndDate = '31-Jan-2010'
	
* Version History:
* -----------------------------------------------------------------------------------------------------------
* Date		Name				Version			Comments
* -----------------------------------------------------------------------------------------------------------
* 08/23/10	Vikram Bade			1.00			Initial Script Development
* 08/17/11	Vikram Bade			1.01			Remove Transaction Code from the Business Object ID
* 02/21/12	Vikram Bade			2.00			Formatted the Stored Procedure as per Procedure Coding Standards
* 11/30/12	Vikram Bade			2.01			Added Profit Center to take care of cut off.
* 01/10/13	Vikram Bade			2.02			Added few other new stat code columns
* 06/10/13  Vikram Bade		    2.03            AWW
* 06/20/14  Vikram Bade			2.04            Add Program Indicator and Middle Market Property
* 02/26/15  Masha Shtaveman		2.05			Modified Amount logic to check IR Effective date
* 05/25/17  Masha Shtaveman		2.06			Modified to use original transaction Booking period and Year 
* 05/12/23	Masha Shtaveman		2.07			Added Inward_Risk_Effective_Date<20220401 /SD-237513
* -----------------------------------------------------------------------------------------------------------
*************************************************************************************************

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
		--Declare Variables
		Declare @SeqCount Int
		Declare @PrevRunEndDate DateTime
		Declare @CheckCount Int
		Declare @PassCheck Bit

		SET @vn_error = 0
		SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
		SET @vn_rows_processed = 0
		SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

BEGIN TRY
	BEGIN TRANSACTION
	
	BEGIN
		--Finally, get the Reserve Result set for GENIUS
		SELECT DISTINCT
				Convert(Varchar(50),Inward_Risk_ID + '_' + Claim_ID + '_' + Convert(Varchar(8),Inward_Risk_Effective_Date) + '_' + Currency_Code) Business_Object_ID
				,Inward_Risk_Corp_ID 
				,Inward_Risk_ID 
				,Inward_Risk_Year
				,Inward_Risk_Effective_Date
				,Inward_Risk_Effective_Time
				,Claim_Corp
				,Claim_ID
				,Product_Line
				,Coverage_Line
				,Coverage_Sub_Line
				,Claim_Feature
				,Disposition
				 ,'ULL' Transaction_Code
				,Convert(numeric(16, 2),
				CASE 
				 WHEN Inward_Risk_Effective_Date < 20130301 THEN
					CASE
						When UDF_12_ConstructionInd = 'YES' Then
							Case
								When ISNULL(Underlying_Limit_Amount,0) > 10000000 Then 10000000
								Else isNull(Underlying_Limit_Amount,0)
							End
						Else
							Case
								When ISNULL(Underlying_Limit_Amount,0) > 5000000 Then 5000000
								Else isNull(Underlying_Limit_Amount,0)
							End			
					End
					--ELSE --Inward_Risk_Effective_Date >= 20130301
					WHEN ( Inward_Risk_Effective_Date >= 20130301 AND Inward_Risk_Effective_Date < 20180501) THEN
						Case
								When ISNULL(Underlying_Limit_Amount,0) > 5000000 Then 5000000
								Else isNull(Underlying_Limit_Amount,0)
							End	

					ELSE --Inward_Risk_Effective_Date >= 20180501
						Case
								When ISNULL(Underlying_Limit_Amount,0) >6000000 Then 6000000
								Else isNull(Underlying_Limit_Amount,0)
							End	
					END
				) Amount
				,Currency_Code
				,Transaction_Source
				,Risk_Location_State_Code
				,Loss_Location_State_Code
				,Convert(Numeric(8,0),Convert(Varchar(4),Year(@dtEDWEndDate)) + Convert(Varchar(2),Right(Convert(Varchar(4),'0' + Convert(Varchar(2),Month(@dtEDWEndDate))),2)) + Convert(Varchar(2),Right(Convert(Varchar(4),'0' + Convert(Varchar(2),Day(@dtEDWEndDate))),2))) Direct_Entry_Date
				,Convert(Numeric(6,0),'000000') Direct_Entry_Time
				--,Convert(Numeric(4,0),Year(@dtEDWEndDate)) F_Booking_Period_Year
				--,Convert(Numeric(2,0),Right(Convert(Varchar(4),'0' + Convert(Varchar(2),Month(@dtEDWEndDate))),2)) F_Booking_Period_Period
				,Booking_Period_Year F_Booking_Period_Year
				,Booking_Period_Period F_Booking_Period_Period
				,'Reserve' Transaction_Type
				,Convert(Numeric(8,0),0) Accounting_Period_Start_Date
				,Convert(Numeric(8,0),0) Accounting_Period_End_Date
				,UDF_6_Treaty_Alloc
				,UDF_12_ConstructionInd
				,Inward_Risk_Limit_Amount
				,'A' UDF_7_ULL_Indicator
				,EDW_ReInsuranceDesig
				,UDF_8_ReInsuranceDesig
				,EDW_ReInsuranceDesig2
				,UDF_9_ReInsuranceDesig2	
				,UDF_1_Financial_Type
				,EDW_Catastrophe_Code
				,Catastrophe_Code
				,EDW_Profit_Center_Code
				,Profit_Center_Code
				,ASLOB_Code
				,UDF_22_ClaimSection	
				,UDF_15_Master_Indicator
				,EDW_Affiliate_Branch
				,UDF_23_Affiliate_Branch,EDW_Program_Indicator,EDW_Other_Indicator,UDF_24_Program_Indicator,UDF_13_Other_Indicator				
			FROM [Procede].[STG_InwardLossData]
			Where Transaction_Source = 'IVOS'
				And Product_Line = 'C1'
				and Inward_Risk_Effective_Date<20220401 --05122023
	END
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
