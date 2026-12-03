-- Database: Dashboard
-- Schema: stage
-- Procedure: usp_load_limits


CREATE PROCEDURE stage.usp_load_limits
AS

     /*************************************************************************************
      **   Name:     stage.usp_load_limits
      **   Desc:     Stages Dashboard Limit and Attachment data
      **   Tables:   EDW_PREPROD.dbo.MAP_POLICY_DIRECT, ATT_PLCY_SECT_DET_EDW, 
      **                          EDW_PREPROD.WHSUSR.RS_Direct_Underwriting
      **               
      **
      **    Date:	Author:         Description:
      **    ----------  ------------    ----------------------------------------------------
      **    2021-05-04	Brent Dej	Stages limit & attachment data for dashboard process
      **
      **************************************************************************************/

    SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
    SET XACT_ABORT ON 
    DECLARE @vdt_date_key int = (SELECT etl.dbo.get_day_key(GETDATE()))            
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
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID)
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
    
            SET @vn_error_severity = 1 ;
            SET @vn_error_state = 10 ;
            RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

        END

    ELSE 
        BEGIN

            BEGIN TRY 


                BEGIN TRANSACTION 
         
                        
                        
         	IF EXISTS (SELECT * from dashboard.sys.tables WHERE object_id=object_id('dashboard.stage.map_limits') )
         		DROP TABLE dashboard.stage.map_limits  
			
 
                SELECT map_limit_key = IDENTITY(INT, 1,1)
                      , mpd.MSTR_PLCY_CD collate SQL_Latin1_General_CP1_CI_AS AS MSTR_PLCY_CD
                      , CONVERT(NUMERIC(20, 2) , MAX(ROUND(ISNULL(sd.OCC_LIMIT, 0.00), 0))) AS Limit_Base
                      , CONVERT(NUMERIC(20, 2) , MAX(ROUND(ISNULL(sd.OCC_LIMIT, 0.00) * ISNULL(sd.OCC_EXCH_RT, 0.00), 0))) AS Limit_USD
                      , CONVERT(NUMERIC(20, 2), MAX(ROUND(ISNULL(sd.OCC_ATTACH, 0.00), 0))) AS Attach_Base 
                      , CONVERT(NUMERIC(20, 2), MAX(ROUND(ISNULL(sd.OCC_ATTACH, 0.00) * ISNULL(sd.OCC_EXCH_RT, 0.00), 0))) AS Attach_USD
                      , MAX(CASE sd.PLCY_SD_RECUR_FLG WHEN 'No' THEN 0 ELSE 1 END)  AS Renewable
                      , insert_day_key=@vdt_date_key
                INTO  dashboard.stage.map_limits
                FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
                        INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW sd ON mpd.PLCY_SECT_DET = sd.BE_ID
                        INNER JOIN EDW_PREPROD.WHSUSR.RS_Direct_Underwriting rs ON rs.DIRECT_MSTR_PLCY_OID = mpd.BE_ID
                WHERE   sd.END_DATE = '12/31/9999'
                GROUP BY mpd.MSTR_PLCY_CD
                HAVING  MAX(ISNULL(sd.OCC_LIMIT, 0.00)) <> 0
                        OR MAX(ISNULL(sd.OCC_ATTACH, 0.00)) <> 0
                  
  
                SET @vn_rows_processed = ROWCOUNT_BIG()
                
                CREATE CLUSTERED INDEX [IX_map_limits_mstr_plcy_cd] ON [stage].[map_limits] ([MSTR_PLCY_CD])

                  
        					                                                                   
            /*Gather info for etl_controller*/
                                                
                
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
                        ROLLBACK TRANSACTION ;
                    END

                SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

                SET @vs_user_message = 'Error: Loading stage.map_policies between '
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

                SET @vs_user_message = ERROR_MESSAGE() ;
                SET @vn_error_severity = ERROR_SEVERITY() ;
                SET @vn_error_state = ERROR_STATE() ;

                RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

            END CATCH     

        END




