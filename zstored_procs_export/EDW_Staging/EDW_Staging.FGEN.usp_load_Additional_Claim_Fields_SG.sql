-- Database: EDW_Staging
-- Schema: FGEN
-- Procedure: usp_load_Additional_Claim_Fields_SG


CREATE PROCEDURE FGEN.usp_load_Additional_Claim_Fields_SG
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
        
        DECLARE @source_key TINYINT;
        SELECT  @source_key = source_key
        FROM    Insight.dbo.sources
        WHERE   source_name = 'FGEN SINGAPORE'
        
        DELETE  EDW_Staging.FGEN.Additional_Claim_Fields
        WHERE   source_key = @source_key; 

                INSERT  INTO EDW_Staging.FGEN.Additional_Claim_Fields
				(
						  clm_cd					
						 ,notifier_name
						 ,notifcation_status
						 ,is_claim_fasttrack
						 ,primary_claim_handler
						 ,is_via_fasttrack
						 ,source_key
				)
                SELECT   DISTINCT
						 claim.CLAIMNO AS clm_cd
						,CASE WHEN p_notifier.FULL_NAME IS NULL OR p_notifier.FULL_NAME = '' THEN 'Uncoded' ELSE p_notifier.FULL_NAME END AS notifier_name
					    ,CASE WHEN claim_sg.NOTIFICATION_STATUS IS NULL OR claim_sg.NOTIFICATION_STATUS = '' THEN 'Uncoded' ELSE claim_sg.NOTIFICATION_STATUS END AS notifcation_status
						,CASE WHEN mvm.FASTTRACK = 'Y' THEN 1 ELSE 0 END AS is_claim_fasttrack
						,CASE WHEN (claim_sg.PRIMARY_CLAIMS_HANDLER_CD IS NULL OR  claim_sg.PRIMARY_CLAIMS_HANDLER_CD = '') THEN 'Uncoded' ELSE  claim_sg.PRIMARY_CLAIMS_HANDLER_CD END AS primary_claim_handler
						,CASE WHEN vft.VIA_FT = 'Y' THEN 1 ELSE 0 END AS is_via_fasttrack
						,@source_key AS source_key
						
                FROM    AW_SRC.FGEN_SG.FICC_S_CHDR AS claim WITH (NOLOCK)												
						LEFT OUTER JOIN AW_SRC.FGEN_SG.PARTY AS p_notifier WITH (NOLOCK) ON p_notifier.PARTYID = claim.CLIENTCD COLLATE DATABASE_DEFAULT					
						LEFT OUTER JOIN AW_SRC.FGEN_SG.FICC_M_CHDR_SG AS claim_sg WITH (NOLOCK) ON claim_sg.CLAIMNO = claim.CLAIMNO COLLATE DATABASE_DEFAULT					
																								   AND claim_sg.NOTIFICATION_STATUS IS NOT NULL 
																								   AND claim_sg.NOTIFICATION_STATUS <> '' 
																								   AND claim_sg.PRIMARY_CLAIMS_HANDLER_CD <> ''
						LEFT OUTER JOIN 
							AW_SRC.FGEN_SG.FICC_M_CMOVT AS mvm WITH (NOLOCK) ON mvm.CLAIMNO = claim.CLAIMNO COLLATE DATABASE_DEFAULT					
							AND mvm.MVMTNO = (SELECT MAX(mvm2.MVMTNO) FROM AW_SRC.FGEN_SG.FICC_M_CMOVT AS mvm2 WHERE mvm2.CLAIMNO = mvm.CLAIMNO 					)
						LEFT OUTER JOIN (SELECT DISTINCT CLAIMNO, VIA_FT FROM AW_SRC.FGEN_SG.FICC_M_CHDR WITH (NOLOCK)) AS vft ON claim.CLAIMNO = vft.CLAIMNO COLLATE DATABASE_DEFAULT					
                 

        SET @vn_rows_processed = ROWCOUNT_BIG();        		

		/*Gather info for etl_controller*/
			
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


