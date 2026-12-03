-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_PROCEDE_RI_CERTIFICATE


CREATE PROCEDURE [dbo].[usp_load_LOOKUP_PROCEDE_RI_CERTIFICATE]
AS 
/*****************************************************************************
	**		Name:	dbo.usp_load_LOOKUP_PROCEDE_RI_CERTIFICATE
	**		Desc:	This proc loads data into
	**          EDW_PREPROD.dbo.usp_load_LOOKUP_PROCEDE_RI_CERTIFICATE
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		27/03/2020	Jerry Fernandez  Initial version.
	**		01/02/2024	Tom Pickrell     Change to left outer join to src_procede_db.[dbo].[V_Procede_CededTranBillingInvoice] table
    **      10/06/2024	Pratik Agarwal	 Changed the Truncate statement to Delete statement to Delete and Load the Current period Data.

	******************************************************************************/
	
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED
	
    SET NOCOUNT ON
   -- SET ANSI_WARNINGS OFF 
	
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
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION

      DELETE FROM EDW_PREPROD.dbo.LOOKUP_PROCEDE_RI_CERTIFICATE 
	  WHERE [CREATED_DATE] IN (
									SELECT DISTINCT INV.CreationTimeStamp 
									FROM [SRC_PROCEDE_DB].[dbo].[V_Procede_RI_Claim_TRX] TRX 
									LEFT  JOIN  
										 src_procede_db.[dbo].[V_Procede_CededTranBillingInvoice] INV
												ON TRX.ContractLayerParticipantUID = inv.ContractLayerParticipantUID
												and  trx.CededTransactionSubHdrUID = inv.CededTransactionSubHdrUID
									WHERE INV.CreationTimeStamp IS NOT NULL
								)

      INSERT INTO [dbo].[LOOKUP_PROCEDE_RI_CERTIFICATE]
           ([Ceded_Policy_Number]
           ,[Ceded_Policy_Name]
           ,[Contract_Layer_Code]
           ,[Claim_Number]
           ,[Claimant_ID]
           ,[INSURED_COMPANY_CODE]
           ,[BILLING_INVOICE_NUMBER]
           ,[FIRST_BILLED_DATE]
           ,[CREATED_DATE])

  	SELECT DISTINCT
						 trx.ContractCode as Ceded_Policy_Number
						, trx.ContractName as Ceded_Policy_Name
						, TRX.ContractLayerCode as Contract_Layer_Code
						, trx.ClaimID as Claim_Number
						, trx.ClaimantID as Claimant_ID
						, trx.InsuredCompanyCode as INSURED_COMPANY_CODE
						, INV.BillingInvoiceNumber AS BILLING_INVOICE_NUMBER
						, Inv.FirstBilledDate AS FIRST_BILLED_DATE
						, Inv.CreationTimeStamp AS CREATED_DATE
				
               FROM    [SRC_PROCEDE_DB].[dbo].[V_Procede_RI_Claim_TRX] TRX 
							 LEFT JOIN src_procede_db.[dbo].[V_Procede_CededTranBillingInvoice] INV
						ON TRX.ContractLayerParticipantUID = inv.ContractLayerParticipantUID
						and  trx.CededTransactionSubHdrUID = inv.CededTransactionSubHdrUID
				WHERE  Inv.FirstBilledDate IS NOT NULL
						AND Inv.CreationTimeStamp IS NOT NULL
				ORDER BY Inv.FirstBilledDate DESC
						
		
		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                          @vn_max_event_id)
                                         
        SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                       FROM     etl.dbo.DAY
                                       WHERE    today = 1
                                     )    

		/*Update etl_controller:*/
                       
        EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @vn_max_event_id						
						
        COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION;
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

        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH	

