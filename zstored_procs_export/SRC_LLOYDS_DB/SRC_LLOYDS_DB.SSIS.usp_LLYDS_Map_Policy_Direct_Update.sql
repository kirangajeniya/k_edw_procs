-- Database: SRC_LLOYDS_DB
-- Schema: SSIS
-- Procedure: usp_LLYDS_Map_Policy_Direct_Update


CREATE PROCEDURE SSIS.usp_LLYDS_Map_Policy_Direct_Update
AS
    SET NOCOUNT ON;
	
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
        @vs_object_name VARCHAR(50);

    SET @vn_error = 0;
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID);
    SET @vn_rows_processed = 0;
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

    BEGIN TRY 

        BEGIN TRANSACTION; 


/************************************************************
Added by rmotiani on 01/13/2011 per email from geastaugh
Update ACTUARIAL_LOB
************************************************************/

        UPDATE  att_plcy
        SET     ACTUARIAL_LOB = ISNULL(actuarialLOB, 'Uncoded')
        FROM    EDW_PREPROD.dbo.ATT_PLCY_LLYDS att_plcy
                INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT_LLYDS pol ON att_plcy.MSTR_PLCY_CD = pol.MSTR_PLCY_CD
                LEFT OUTER JOIN EDW_Staging.dbo.stg_cbe_policy_act_lob act_lob ON pol.BRANCH_NAME = act_lob.BranchName COLLATE DATABASE_DEFAULT
                                                              AND pol.PLCY_PROD_GRP_NAME = act_lob.ProductGroupName COLLATE DATABASE_DEFAULT
                                                              AND pol.PLCY_PROD_DEPT_NAME = act_lob.ProductDepartmentName COLLATE DATABASE_DEFAULT
                                                              AND pol.LOB_NAME = act_lob.SectionName COLLATE DATABASE_DEFAULT
                                                              AND pol.PLCY_COV_TYPE_NAME = act_lob.PolicyCoverageType COLLATE DATABASE_DEFAULT
                                                              AND act_lob.policysource = 'OPENBOX'
                                                              AND ISNULL(act_lob.MasterAffiliateFlag,'')='';

        UPDATE  att_plcy
        SET     ACTUARIAL_LOB = ISNULL(actuarialLOB, 'Uncoded')
        FROM    EDW_PREPROD.dbo.ATT_PLCY_EDW att_plcy
                INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT_LLYDS pol ON att_plcy.MSTR_PLCY_CD = pol.MSTR_PLCY_CD
                LEFT OUTER JOIN EDW_Staging.dbo.stg_cbe_policy_act_lob act_lob ON pol.BRANCH_NAME = act_lob.BranchName COLLATE DATABASE_DEFAULT
                                                              AND pol.PLCY_PROD_GRP_NAME = act_lob.ProductGroupName COLLATE DATABASE_DEFAULT
                                                              AND pol.PLCY_PROD_DEPT_NAME = act_lob.ProductDepartmentName COLLATE DATABASE_DEFAULT
                                                              AND pol.LOB_NAME = act_lob.SectionName COLLATE DATABASE_DEFAULT
                                                              AND pol.PLCY_COV_TYPE_NAME = act_lob.PolicyCoverageType COLLATE DATABASE_DEFAULT
                                                              AND act_lob.policysource = 'OPENBOX'
                                                              AND ISNULL(act_lob.MasterAffiliateFlag,'')='';
/********************
Update Broker Group
********************/

        UPDATE  map
        SET     HIGHLVL_BRKRGRP_NAME = BrokerGroupRegion ,
                HIGHLVL_BRKRGRP_CD = RBGCode ,
                HIGHLVL_BRKRGRP = RBGCode ,
                BRKRGRP_NAME = MasterBrokerGroup ,
                BRKRGRP_CD = BGCode ,
                BRKRGRP = BGCode
        FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT_LLYDS map
                INNER JOIN EDW_Staging.dbo.MAP_BROKER_GROUPS grp ON BRKR_CD = BrokerCode COLLATE DATABASE_DEFAULT;


						
		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG();
        SET @vn_last_processed_event_id = SCOPE_IDENTITY();
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                          @vn_max_event_id);
                                         
        SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                       FROM     ETL.dbo.day
                                       WHERE    today = 1
                                     );    

		/*Update etl_controller:*/
                       
        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @vn_max_event_id;						
						
        COMMIT TRANSACTION; 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION;
            END;

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

        SET @vs_user_message = 'Error: Loading table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.';

		/*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id;
            
		/*Log error in error_log table */

        EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team';

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state );

    END CATCH;	


