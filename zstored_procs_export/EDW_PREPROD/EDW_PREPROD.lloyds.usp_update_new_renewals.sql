-- Database: EDW_PREPROD
-- Schema: lloyds
-- Procedure: usp_update_new_renewals


--exec lloyds.usp_update_new_renewals


CREATE PROCEDURE lloyds.usp_update_new_renewals
AS
 /*****************************************************************************
  **   Name:		lloyds.usp_update_new_renewals
  **   Desc:		Post build fixes
  **   Tables:	edw_preprod.dbo.map_policy_direct
  **               
  **
  **    Date:		      Author:            Description:
  **    ----------    ------------       ----------------------------
  **    06/03/2015    Robert Mc Gonigle  Initial creation.
  **                                     Break edw_preprod.dbo.usp_lloyds_post_build
  **                                     into smaller procs for easier maintenance.
  **                                     AccuRev 1454, INC0210119, CCB #5163.
  **    06/11/2015    Robert Mc Gonigle  Updated renewals logic.
  **                                     AccuRev 1471, 1471 INC0212102, CCB #5199.
  **    07/07/2015    Robert Mc Gonigle  Added code to update etl_controller.
  **                                     AccuRev 1531, INC0215914, CCB #5269.  
  ******************************************************************************/

    SET NOCOUNT ON
    SET ANSI_WARNINGS ON 
                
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
        @vs_object_name VARCHAR(50) ,
        @v_summary_data_found INT = 0 ,
        @v_start_period VARCHAR(8) = '1900/01' ,
        @vs_accounting_period VARCHAR(10) ,
        @vs_cut_off_date VARCHAR(10) ,
        @vdt_current_date DATETIME ,
        @vn_accounting_period INT= 0 ,
        @vdt_accounting_date DATETIME

    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    IF NOT EXISTS ( SELECT  etl_controller_key
                    FROM    ETL.dbo.etl_controller
                    WHERE   process_name = @vs_process_name )
        BEGIN
              
            SET @vs_user_message = 'Error: Initial logging failed '
                + @vs_process_name + '.  Process was halted.'
                            
            /*Log error in error_log table */

            EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
                @object_name = @vs_object_name,
                @user_message = @vs_user_message, @status = 0,
                @remedy = 'Contact EDW team'

            /*Raise error to SQL Agent*/
        
            
            SET @vn_error_severity = 1;
            SET @vn_error_state = 10;
            RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )
        END

    ELSE
        BEGIN

            BEGIN TRY 

                BEGIN TRANSACTION 
                                  
        -- update new.renewal + renew business
                UPDATE  mpd
                SET     RENEW_BUS_CD = CASE WHEN t1.rType = 'Renewal' THEN 'Y'
                                            ELSE 'N'
                                       END ,
                        RENEW_BUS_NAME = CASE WHEN t1.rType = 'Renewal'
                                              THEN 'Renewal'
                                              ELSE 'New Business'
                                         END ,
                        RENEW_BUS = CASE WHEN t1.rType = 'Renewal'
                                         THEN '25701484'
                                         ELSE '24846404'
                                    END ,
                        NEW_RENEW = CASE WHEN t1.rType = 'Renewal'
                                         THEN '7053922'
                                         ELSE '7053918'
                                    END ,
                        NEW_RENEW_CD = CASE WHEN t1.rType = 'Renewal' THEN '2'
                                            ELSE '1'
                                       END ,
                        NEW_RENEW_NAME = CASE WHEN t1.rType = 'Renewal'
                                              THEN 'Renewal'
                                              ELSE 'New'
                                         END
                FROM    (
SELECT DISTINCT LEFT(p.sPolicyReference, 7) AS stub
                                , p.sPolicyReference AS currPolicy
                                , topa.sActivity AS rType
                            FROM AW_SRC.openbox_insight.Policy p
                            LEFT JOIN AW_SRC.openbox_insight.TypeOfPolicyActivity topa
                            ON p.ltypeofpolicyactivitykey = topa.ltypeofpolicyactivitykey
                            WHERE 1 = 1
                                AND p.sPolicyReference NOT LIKE '%/%'
                                AND p.sPolicyReference LIKE 'P%' 
                        ) t1
                        INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd ON t1.currPolicy = mpd.PLCY_NBR COLLATE database_default

--Update commission %
                UPDATE  coguda00
                SET     COMM_P_1 = DeductionPC
                FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT coguda00
                        INNER JOIN ( SELECT  DISTINCT
                                            policy_reference ,
                                            d.DeductionPC
                                     FROM   insight.mapping.policies p
                                            INNER JOIN insight.mapping.policy_section_details psd ON psd.policy_mapping_key = p.policy_mapping_key
                                            INNER JOIN insight.mapping.openbox_underwriting_transactions o ON o.policy_section_detail_mapping_key = psd.policy_section_detail_mapping_key
                                            INNER JOIN AW_SRC.openbox_insight.PolicyLiabilityDeduction d ON o.deduction_external_key = d.lPolicyLiabilityDeductionKey
                                     WHERE  psd.end_day_key IS NULL
                                            AND o.end_day_key IS NULL 
                                --AND policy_reference = 'P01944L13A'
                                            AND d.lTypeOfDeductionKey = 19
                                   ) AS a ON coguda00.PLCY_NBR = a.policy_reference COLLATE database_default

							/*Update etl_controller:*/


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
                    + CAST(@vn_last_processed_event_id + 1 AS VARCHAR)
                    + ' and ' + CAST(@vn_max_event_id AS VARCHAR) + '.'

                                /*Update etl_controller:*/

                EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
                    @pn_rows_processed = @vn_rows_processed,
                    @pdt_process_start_datetime = @vdt_process_start_datetime,
                    @pdt_data_datetime = @vdt_data_datetime,
                    @pdt_process_end_datetime = @vdt_process_end_datetime,
                    @pn_error_number = @vn_error,
                    @ps_comment = @vs_user_message,
                    @pn_max_processed_event_id = @vn_max_event_id
            
                                /*Log error in error_log table */

                EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
                    @object_name = @vs_object_name,
                    @user_message = @vs_user_message, @status = 0,
                    @remedy = 'Contact EDW team'

                                /*Raise error to SQL Agent*/

                SET @vs_user_message = ERROR_MESSAGE();
                SET @vn_error_severity = ERROR_SEVERITY();
                SET @vn_error_state = ERROR_STATE();

                RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

            END CATCH     

        END

