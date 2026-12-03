-- Database: Dashboard
-- Schema: stage
-- Procedure: usp_load_map_policies


CREATE PROCEDURE [stage].[usp_load_map_policies]
AS /*****************************************************************************
            **   Name:  stage.usp_load_map_policies
            **   Desc:     stages Dashboard map_policies data
            **   Tables:   aw_edw.legacy.genius_map_policies and darwin_map_policies
            **               
            **
            **    Date:			Author:             Description:
            **    ----------    ------------        ---------------------------------------
            **    2012-02-27	Neil Reilly			Stages map_policies data for dashboard process
            **		6/11/12		rmm			added index to remove table scan on MPD
			**		6/13/12		rmm			added index to map_policies
            **		7/13/12		rmm			added idx_load_map_policies2
					11/14/12	rmm			changed to select into, too many rows to process for insert into
					2/1/13		rmm			added stats
            **    2017-03-09    Brent Dej           Add broker city
 ******************************************************************************/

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


                IF NOT EXISTS (SELECT * FROM edw_preprod.sys.indexes WHERE name = 'idx_load_map_policies' AND object_id=object_id('edw_preprod.dbo.map_policy_direct'))
				CREATE INDEX idx_load_map_policies ON edw_preprod.dbo.map_policy_direct (MSTR_PLCY_CD) INCLUDE ( MSTR_PLCY_CD_1 ,ASSRD_NAIC ,BRKR_ST ,PLCY_REC_TYPE_NAME ,INCEPT__1 ,BRCH_GRP_NAME ,PLCY_STAT_NAME ,REASON_NAME ,BRKRGRP_NAME ,RENEW_BUS_NAME ,EXP__1 ,ASSMD_DIRECT_NAME ,PROD_GRP_NAME ,PLCY_PROD_DEPT_NAME ,SECT_NAME ,PLCY_COV_TYPE_NAME ,BRKR_LEGAL_NM ,ASSRD_LEGAL_NM ,ASSRD_D_AND_B ,ASSRD_CTRY ,ASSRD_ST ,UW_NAME ,REASSRD_LEGAL_NM ,BE_ID ,BRKR_CD ,PLCY_LOB_NAME ,PLCY_SECT_DET ,PLCY_NBR ,BRANCH_NAME ,RISK_LOC_ST_CD,INWD_OTWD_CD,COV,    UW_LAST_NM)




                BEGIN TRANSACTION 
         
                        
                        
         				IF EXISTS (select * from dashboard.sys.tables where object_id=object_id('dashboard.stage.map_policies') )
         				DROP TABLE dashboard.stage.map_policies  
			
                        SELECT  DISTINCT  
									map_policy_key = IDENTITY(INT, 1,1),
									MSTR_PLCY_CD collate SQL_Latin1_General_CP1_CI_AS as MSTR_PLCY_CD ,
                                    MSTR_PLCY_CD_1 collate SQL_Latin1_General_CP1_CI_AS as MSTR_PLCY_CD_1 ,
                                    ASSRD_NAIC collate SQL_Latin1_General_CP1_CI_AS as ASSRD_NAIC ,
                                    BRKR_ST collate SQL_Latin1_General_CP1_CI_AS as BRKR_ST ,
                                    PLCY_REC_TYPE_NAME collate SQL_Latin1_General_CP1_CI_AS as PLCY_REC_TYPE_NAME ,
                                    INCEPT__1 ,
                                    BRCH_GRP_NAME collate SQL_Latin1_General_CP1_CI_AS as BRCH_GRP_NAME ,
                                    PLCY_STAT_NAME collate SQL_Latin1_General_CP1_CI_AS as PLCY_STAT_NAME ,
                                    REASON_NAME collate SQL_Latin1_General_CP1_CI_AS as REASON_NAME ,
                                    BRKRGRP_NAME collate SQL_Latin1_General_CP1_CI_AS as BRKRGRP_NAME ,
                                    RENEW_BUS_NAME collate SQL_Latin1_General_CP1_CI_AS as RENEW_BUS_NAME ,
                                    EXP__1 ,
                                    ASSMD_DIRECT_NAME collate SQL_Latin1_General_CP1_CI_AS as ASSMD_DIRECT_NAME ,
                                    PROD_GRP_NAME collate SQL_Latin1_General_CP1_CI_AS as PROD_GRP_NAME ,
                                    PLCY_PROD_DEPT_NAME collate SQL_Latin1_General_CP1_CI_AS as PLCY_PROD_DEPT_NAME ,
                                    SECT_NAME collate SQL_Latin1_General_CP1_CI_AS as SECT_NAME ,
                                    PLCY_COV_TYPE_NAME collate SQL_Latin1_General_CP1_CI_AS as PLCY_COV_TYPE_NAME ,
                                    BRKR_LEGAL_NM collate SQL_Latin1_General_CP1_CI_AS as BRKR_LEGAL_NM ,
                                    ASSRD_LEGAL_NM collate SQL_Latin1_General_CP1_CI_AS as ASSRD_LEGAL_NM ,
                                    ASSRD_D_AND_B collate SQL_Latin1_General_CP1_CI_AS as ASSRD_D_AND_B ,
                                    ASSRD_CTRY collate SQL_Latin1_General_CP1_CI_AS as ASSRD_CTRY ,
                                    ASSRD_ST collate SQL_Latin1_General_CP1_CI_AS as ASSRD_ST ,
                                    UW_NAME collate SQL_Latin1_General_CP1_CI_AS as UW_NAME ,
                                    REASSRD_LEGAL_NM collate SQL_Latin1_General_CP1_CI_AS as REASSRD_LEGAL_NM ,
                                    BE_ID collate SQL_Latin1_General_CP1_CI_AS as BE_ID ,
                                    BRKR_CD collate SQL_Latin1_General_CP1_CI_AS as BRKR_CD ,
                                    PLCY_LOB_NAME collate SQL_Latin1_General_CP1_CI_AS as PLCY_LOB_NAME ,
                                    PLCY_SECT_DET collate SQL_Latin1_General_CP1_CI_AS as PLCY_SECT_DET ,
                                    PLCY_NBR collate SQL_Latin1_General_CP1_CI_AS as PLCY_NBR ,
                                    BRANCH_NAME collate SQL_Latin1_General_CP1_CI_AS as BRANCH_NAME ,
                                    RISK_LOC_ST_CD collate SQL_Latin1_General_CP1_CI_AS as RISK_LOC_ST_CD,
									INWD_OTWD_CD collate SQL_Latin1_General_CP1_CI_AS as INWD_OTWD_CD,
									COV collate SQL_Latin1_General_CP1_CI_AS as COV,    
									UW_LAST_NM collate SQL_Latin1_General_CP1_CI_AS as UW_LAST_NM,                                
                                    insert_day_key=@vdt_date_key,
                                    BRKR_ADDR_LN_3, BRKR_POSTAL_CD
											into dashboard.stage.map_policies
                          FROM      edw_preprod.dbo.MAP_POLICY_DIRECT
                          WHERE MSTR_PLCY_CD_1 IN ('Not classified at this level','1')
                  
                  
                  
							create statistics missing_stats_ASSRD_NAIC on dashboard.stage.map_policies (ASSRD_NAIC)
							create statistics missing_stats_BRANCH_NAME on dashboard.stage.map_policies (BRANCH_NAME)
							create statistics missing_stats_BRKR_CD on dashboard.stage.map_policies (BRKR_CD)
							create statistics missing_stats_MSTR_PLCY_CD on dashboard.stage.map_policies (MSTR_PLCY_CD)
							create statistics missing_stats_PLCY_PROD_DEPT_NAME on dashboard.stage.map_policies (PLCY_PROD_DEPT_NAME)
							create statistics missing_stats_PLCY_LOB_NAME on dashboard.stage.map_policies (PLCY_LOB_NAME)
                  
                  
        					                                                                   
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




