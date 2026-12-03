-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_PD_PRODUCT

    
     CREATE PROCEDURE dbo.usp_load_LOOKUP_PD_PRODUCT
     AS
    
/************************************************************************************************************************************
 
**                                   Name:        dbo.usp_load_LOOKUP_PD_PRODUCT
**                                   Desc:          This proc loads data into - EDW_PREPROD.dbo.LOOKUP_PD_PRODUCT Table
**
**                                   Date:                   Author:            Description:
**                                   ----------       -----------------  ---------------------------------------
**                                   10/26/2021       CDA                                   Initial version. 
**
     
***************************************************************************************************************************************/
                   
         SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED
                   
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
    
                                        TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_PD_PRODUCT];
                                       
									   --insert from Dragon
                                        INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_PD_PRODUCT]     
                                            (
												PD_PRODUCT_NAME,	
												PD_PRODUCT_DESCRIPTION,	
												ACTIVE_VS_INACTIVE,	
												INSURANCE_LINE_NAME,	
												POLICY_FORM_CODE,	
												POLICY_FORM,
												PRODUCT_SOURCE
                                            )
										SELECT P.PD_PRODUCT_NAME,
												PD_PRODUCT_DESCRIPTION,
												PF.ACTIVE_VS_INACTIVE,
												I.INSURANCE_LINE_NAME,
												PF.POLICY_FORM_CODE,
												PF.POLICY_FORM,
												'DRAGON'
										FROM aw_src.[darwin].MVD_PD_PRODUCT P
										JOIN aw_src.[darwin].MVD_V_PRODUCT_POLICY_FORM PF ON PF.INSURANCE_LINE_ID = P.PD_PRODUCT_INSURANCE_LINE_ID 
											AND PF.PRODUCT_ID = P.PD_PRODUCT_ID
										JOIN aw_src.[darwin].mvd_insurance_line I ON I.INSURANCE_LINE_ID = PF.INSURANCE_LINE_ID;
                                       
										--INSERT from Genius 										
                                        INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_PD_PRODUCT]     
                                            (
												PD_PRODUCT_NAME,	
												PD_PRODUCT_DESCRIPTION,	
												ACTIVE_VS_INACTIVE,	
												INSURANCE_LINE_NAME,	
												POLICY_FORM_CODE,	
												POLICY_FORM,
												PRODUCT_SOURCE
                                            )
												SELECT 
												CVV236 AS PD_PRODUCT_NAME, 
												CVV236 AS PD_PRODUCT_DESCRIPTION,
												'-9999'AS ACTIVE_VS_INACTIVE, 
												'-9999' AS INSURANCE_LINE_NAME,
												CVV243 as POLICY_FORM_CODE,
												CVV235 AS POLICY_FORM,
												'GENIUS'
												FROM SRC_GENIUS_DB.dbo.ZHCVDF00 WHERE CVVG01 = 'PF';
										
                                       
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
    
