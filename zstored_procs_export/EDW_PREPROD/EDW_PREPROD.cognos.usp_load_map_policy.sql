-- Database: EDW_PREPROD
-- Schema: cognos
-- Procedure: usp_load_map_policy


CREATE PROCEDURE [cognos].[usp_load_map_policy] (@source_key TINYINT, @policy_level TINYINT)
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

        INSERT  INTO EDW_PREPROD.cognos.map_policy
                ( policy_level ,
                  be_id ,
                  start_date ,
                  end_date ,
                  BRCH_GRP ,
                  HIGHLVL_BRKRGRP ,
                  SKELETON_RISK_FLG ,
                  AUTHORIZED_FLG ,
                  MASTERCLASS1 ,
                  RENEW_BUS ,
                  ASSMD_DIRECT ,
                  RISK_LOC_REG ,
                  RISK_LOC_CTRY ,
                  RISK_LOC_ST ,
                  GEO_CLASS ,
                  CONST ,
                  PLCY_INTRNL_STAT ,
                  PLCY_COV_TYPE ,
                  INWD_OTWD ,
                  PLCY_TYPE ,
                  NEW_RENEW ,
                  PLCY_FORM ,
                  PLCY_TERM ,
                  CANC_TERM ,
                  REASON ,
                  INST_FREQ ,
                  PLCY_STAT ,
                  PLCY_REC_TYPE ,
                  CTRY_OF_ORIG ,
                  NBR_OF_INST ,
                  LOB ,
                  PUC ,
                  UW ,
                  U_A ,
                  INSRD ,
                  ASSRD ,
                  REASSRD ,
                  RSC ,
                  ORIG_BRKR ,
                  CAPTIVE ,
                  BRKR_CONT ,
                  ORIG_BRKR_CONT_CD ,
                  MSTR_PLCY_CD ,
                  MSTR_PLCY_CD_1 ,
                  MSTR_PLCY_CD_2 ,
                  MSTR_PLCY_CD_3 ,
                  PLCY_SECT_DET ,
                  PLCY ,
                  PLCY_SECT ,
                  COV ,
                  BRKRGRP ,
                  BRANCH ,
                  ASLOB ,
                  NYFTZ ,
                  BRKR ,
                  SECT ,
                  WRDNG ,
                  LOSSADJUSTER ,
                  SUBJ ,
                  PLCY_LOB ,
                  PROD ,
                  PLCY_PROD_GRP ,
                  PLCY_PROD_DEPT ,
                  PLCY_PROD_SECT ,
                  PROD_DEPT ,
                  QUOTE_FLAG ,
                  old_be_id ,
                  insert_datetime ,
                  source_key ,
                  hash_value,
                  reversal_flag_1,
                  reversal_hash_1
                )
                SELECT  policy_level ,
                        be_id ,
                        start_date ,
                        '9999-12-31' ,
                        BRCH_GRP ,
                        HIGHLVL_BRKRGRP ,
                        SKELETON_RISK_FLG ,
                        AUTHORIZED_FLG ,
                        MASTERCLASS1 ,
                        RENEW_BUS ,
                        ASSMD_DIRECT ,
                        RISK_LOC_REG ,
                        RISK_LOC_CTRY ,
                        RISK_LOC_ST ,
                        GEO_CLASS ,
                        CONST ,
                        PLCY_INTRNL_STAT ,
                        PLCY_COV_TYPE ,
                        INWD_OTWD ,
                        PLCY_TYPE ,
                        NEW_RENEW ,
                        PLCY_FORM ,
                        PLCY_TERM ,
                        CANC_TERM ,
                        REASON ,
                        INST_FREQ ,
                        PLCY_STAT ,
                        PLCY_REC_TYPE ,
                        CTRY_OF_ORIG ,
                        NBR_OF_INST ,
                        LOB ,
                        PUC ,
                        UW ,
                        U_A ,
                        INSRD ,
                        ASSRD ,
                        REASSRD ,
                        RSC ,
                        ORIG_BRKR ,
                        CAPTIVE ,
                        BRKR_CONT ,
                        ORIG_BRKR_CONT_CD ,
                        MSTR_PLCY_CD ,
                        MSTR_PLCY_CD_1 ,
                        MSTR_PLCY_CD_2 ,
                        MSTR_PLCY_CD_3 ,
                        PLCY_SECT_DET ,
                        PLCY ,
                        PLCY_SECT ,
                        COV ,
                        BRKRGRP ,
                        BRANCH ,
                        ASLOB ,
                        NYFTZ ,
                        BRKR ,
                        SECT ,
                        WRDNG ,
                        LOSSADJUSTER ,
                        SUBJ ,
                        PLCY_LOB ,
                        PROD ,
                        PLCY_PROD_GRP ,
                        PLCY_PROD_DEPT ,
                        PLCY_PROD_SECT ,
                        PROD_DEPT ,
                        QUOTE_FLAG ,
                        old_be_id ,
                        insert_datetime ,
                        source_key ,
                        hash_value,
                        reversal_flag_1,
                        reversal_hash_1
                FROM    (
        MERGE cognos.map_policy t
        USING
            ( SELECT    policy_level ,
                        BE_ID ,
                        START_DATE ,
                        END_DATE ,
                        BRCH_GRP ,
                        HIGHLVL_BRKRGRP ,
                        SKELETON_RISK_FLG ,
                        AUTHORIZED_FLG ,
                        MASTERCLASS1 ,
                        RENEW_BUS ,
                        ASSMD_DIRECT ,
                        RISK_LOC_REG ,
                        RISK_LOC_CTRY ,
                        RISK_LOC_ST ,
                        GEO_CLASS ,
                        CONST ,
                        PLCY_INTRNL_STAT ,
                        PLCY_COV_TYPE ,
                        INWD_OTWD ,
                        PLCY_TYPE ,
                        NEW_RENEW ,
                        PLCY_FORM ,
                        PLCY_TERM ,
                        CANC_TERM ,
                        REASON ,
                        INST_FREQ ,
                        PLCY_STAT ,
                        PLCY_REC_TYPE ,
                        CTRY_OF_ORIG ,
                        NBR_OF_INST ,
                        LOB ,
                        PUC ,
                        UW ,
                        U_A ,
                        INSRD ,
                        ASSRD ,
                        REASSRD ,
                        RSC ,
                        ORIG_BRKR ,
                        CAPTIVE ,
                        BRKR_CONT ,
                        ORIG_BRKR_CONT_CD ,
                        MSTR_PLCY_CD ,
                        MSTR_PLCY_CD_1 ,
                        MSTR_PLCY_CD_2 ,
                        MSTR_PLCY_CD_3 ,
                        PLCY_SECT_DET ,
                        PLCY ,
                        PLCY_SECT ,
                        COV ,
                        BRKRGRP ,
                        BRANCH ,
                        ASLOB ,
                        NYFTZ ,
                        BRKR ,
                        SECT ,
                        WRDNG ,
                        LOSSADJUSTER ,
                        SUBJ ,
                        PLCY_LOB ,
                        PROD ,
                        PLCY_PROD_GRP ,
                        PLCY_PROD_DEPT ,
                        PLCY_PROD_SECT,
                        PROD_DEPT,
                        QUOTE_FLAG ,
                        has_integrity_issue ,
                        source_key ,
                        hash_value,
                        hash_value_1 AS reversal_hash_1
              FROM      AW_STG.cognos.map_policy
            ) AS s
        ON	
			t.source_key = @source_key
			AND t.policy_level = @policy_level
            AND t.be_id = s.be_id
            AND t.end_date = '9999-12-31'

        WHEN NOT MATCHED THEN
            INSERT ( policy_level ,
                     be_id ,
                     start_date ,
                     end_date ,
                     BRCH_GRP ,
                     HIGHLVL_BRKRGRP ,
                     SKELETON_RISK_FLG ,
                     AUTHORIZED_FLG ,
                     MASTERCLASS1 ,
                     RENEW_BUS ,
                     ASSMD_DIRECT ,
                     RISK_LOC_REG ,
                     RISK_LOC_CTRY ,
                     RISK_LOC_ST ,
                     GEO_CLASS ,
                     CONST ,
                     PLCY_INTRNL_STAT ,
                     PLCY_COV_TYPE ,
                     INWD_OTWD ,
                     PLCY_TYPE ,
                     NEW_RENEW ,
                     PLCY_FORM ,
                     PLCY_TERM ,
                     CANC_TERM ,
                     REASON ,
                     INST_FREQ ,
                     PLCY_STAT ,
                     PLCY_REC_TYPE ,
                     CTRY_OF_ORIG ,
                     NBR_OF_INST ,
                     LOB ,
                     PUC ,
                     UW ,
                     U_A ,
                     INSRD ,
                     ASSRD ,
                     REASSRD ,
                     RSC ,
                     ORIG_BRKR ,
                     CAPTIVE ,
                     BRKR_CONT ,
                     ORIG_BRKR_CONT_CD ,
                     MSTR_PLCY_CD ,
                     MSTR_PLCY_CD_1 ,
                     MSTR_PLCY_CD_2 ,
                     MSTR_PLCY_CD_3 ,
                     PLCY_SECT_DET ,
                     PLCY ,
                     PLCY_SECT ,
                     COV ,
                     BRKRGRP ,
                     BRANCH ,
                     ASLOB ,
                     NYFTZ ,
                     BRKR ,
                     SECT ,
                     WRDNG ,
                     LOSSADJUSTER ,
                     SUBJ ,
                     PLCY_LOB ,
                     PROD ,
                     PLCY_PROD_GRP ,
                     PLCY_PROD_DEPT ,
                     PLCY_PROD_SECT ,
                     PROD_DEPT,
                     QUOTE_FLAG ,
                     old_be_id ,
                     source_key ,
                     hash_value,
                     reversal_flag_1,
                     reversal_hash_1
                   )
            VALUES ( s.policy_level ,
                     s.be_id ,
                     s.start_date ,
                     s.end_date ,
                     s.BRCH_GRP ,
                     s.HIGHLVL_BRKRGRP ,
                     s.SKELETON_RISK_FLG ,
                     s.AUTHORIZED_FLG ,
                     s.MASTERCLASS1 ,
                     s.RENEW_BUS ,
                     s.ASSMD_DIRECT ,
                     s.RISK_LOC_REG ,
                     s.RISK_LOC_CTRY ,
                     s.RISK_LOC_ST ,
                     s.GEO_CLASS ,
                     s.CONST ,
                     s.PLCY_INTRNL_STAT ,
                     s.PLCY_COV_TYPE ,
                     s.INWD_OTWD ,
                     s.PLCY_TYPE ,
                     s.NEW_RENEW ,
                     s.PLCY_FORM ,
                     s.PLCY_TERM ,
                     s.CANC_TERM ,
                     s.REASON ,
                     s.INST_FREQ ,
                     s.PLCY_STAT ,
                     s.PLCY_REC_TYPE ,
                     s.CTRY_OF_ORIG ,
                     s.NBR_OF_INST ,
                     s.LOB ,
                     s.PUC ,
                     s.UW ,
                     s.U_A ,
                     s.INSRD ,
                     s.ASSRD ,
                     s.REASSRD ,
                     s.RSC ,
                     s.ORIG_BRKR ,
                     s.CAPTIVE ,
                     s.BRKR_CONT ,
                     s.ORIG_BRKR_CONT_CD ,
                     s.MSTR_PLCY_CD ,
                     s.MSTR_PLCY_CD_1 ,
                     s.MSTR_PLCY_CD_2 ,
                     s.MSTR_PLCY_CD_3 ,
                     s.PLCY_SECT_DET ,
                     s.PLCY ,
                     s.PLCY_SECT ,
                     s.COV ,
                     s.BRKRGRP ,
                     s.BRANCH ,
                     s.ASLOB ,
                     s.NYFTZ ,
                     s.BRKR ,
                     s.SECT ,
                     s.WRDNG ,
                     s.LOSSADJUSTER ,
                     s.SUBJ ,
                     s.PLCY_LOB ,
                     s.PROD ,
                     s.PLCY_PROD_GRP ,
                     s.PLCY_PROD_DEPT ,
                     s.PLCY_PROD_SECT ,
                     s.PROD_DEPT,
                     s.QUOTE_FLAG ,					 
                     case when s.source_key IN (1,3) then 
                        case when s.policy_level = 1 then s.MSTR_PLCY_CD
                             when s.policy_level = 2 then s.MSTR_PLCY_CD_1
                             when s.policy_level = 3 then s.MSTR_PLCY_CD_2
                             when s.policy_level = 4 then s.MSTR_PLCY_CD_3
                             else 'P' + CAST(be_id AS varchar(10))
                        end
						            --when s.source_key = 2 then CAST(be_id AS varchar(10))
                        else 'P' + CAST(be_id AS varchar(10))
                        end,  --  AS old_be_id,
                     s.source_key ,
                     s.hash_value,
                     0 ,
                     s.reversal_hash_1
                   )
        WHEN MATCHED AND (t.hash_value != s.hash_value) THEN
            UPDATE SET
                    t.end_date = @vdt_process_start_datetime ,
                    t.modify_datetime = GETDATE()					
        OUTPUT
            $Action Action_Out ,
            @vdt_process_start_datetime AS start_date ,
            Deleted.old_be_id ,
            GETDATE() AS insert_datetime ,
            s.policy_level ,
            s.be_id ,
            s.BRCH_GRP ,
            s.HIGHLVL_BRKRGRP ,
            s.SKELETON_RISK_FLG ,
            s.AUTHORIZED_FLG ,
            s.MASTERCLASS1 ,
            s.RENEW_BUS ,
            s.ASSMD_DIRECT ,
            s.RISK_LOC_REG ,
            s.RISK_LOC_CTRY ,
            s.RISK_LOC_ST ,
            s.GEO_CLASS ,
            s.CONST ,
            s.PLCY_INTRNL_STAT ,
            s.PLCY_COV_TYPE ,
            s.INWD_OTWD ,
            s.PLCY_TYPE ,
            s.NEW_RENEW ,
            s.PLCY_FORM ,
            s.PLCY_TERM ,
            s.CANC_TERM ,
            s.REASON ,
            s.INST_FREQ ,
            s.PLCY_STAT ,
            s.PLCY_REC_TYPE ,
            s.CTRY_OF_ORIG ,
            s.NBR_OF_INST ,
            s.LOB ,
            s.PUC ,
            s.UW ,
            s.U_A ,
            s.INSRD ,
            s.ASSRD ,
            s.REASSRD ,
            s.RSC ,
            s.ORIG_BRKR ,
            s.CAPTIVE ,
            s.BRKR_CONT ,
            s.ORIG_BRKR_CONT_CD ,
            s.MSTR_PLCY_CD ,
            s.MSTR_PLCY_CD_1 ,
            s.MSTR_PLCY_CD_2 ,
            s.MSTR_PLCY_CD_3 ,
            s.PLCY_SECT_DET ,
            s.PLCY ,
            s.PLCY_SECT ,
            s.COV ,
            s.BRKRGRP ,
            s.BRANCH ,
            s.ASLOB ,
            s.NYFTZ ,
            s.BRKR ,
            s.SECT ,
            s.WRDNG ,
            s.LOSSADJUSTER ,
            s.SUBJ ,
            s.PLCY_LOB ,
            s.PROD ,
            s.PLCY_PROD_GRP ,
            s.PLCY_PROD_DEPT ,
            s.PLCY_PROD_SECT ,
            s.PROD_DEPT,
            s.QUOTE_FLAG ,
            s.source_key ,
            s.hash_value,
            CASE WHEN ISNULL(s.reversal_hash_1,'') = ISNULL(Deleted.reversal_hash_1,'') THEN 0 ELSE 1 END AS reversal_flag_1,
            s.reversal_hash_1              
	
			) AS MERGE_OUT
                WHERE   MERGE_OUT.Action_Out = 'UPDATE';


						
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

