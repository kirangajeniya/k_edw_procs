-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_prep_map_policy_load


CREATE PROCEDURE dbo.usp_prep_map_policy_load
    (
      @p_source_key TINYINT
    )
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
        @vn_mpd_to_delete INT ,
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

        DECLARE @last_successful_load AS DATETIME = GETDATE() - .5;
         
        -- Force AWW policies to reload in mpd for genius
        if @p_source_key = 2
		BEGIN
			select distinct rtrim(PolicyNumber) as PolicyNumber
			into #aww
			from EDW_Staging.dbo.STG_CBE_AWW
			where source = 'GENIUS'
		END

        if @p_source_key = 2
		BEGIN
			update cmp
			set load_into_mpd = 1
			FROM EDW_PREPROD.cognos.map_policy cmp
			INNER JOIN EDW_PREPROD.cognos.ATT_PLCY al45 ON cmp.MSTR_PLCY_CD collate database_default = al45.MSTR_PLCY_CD and al45.end_date = '12/31/9999'
			INNER JOIN #aww aww on al45.plcy_nbr = aww.PolicyNumber 
			where cmp.source_key = 2 and cmp.end_date = '12/31/9999'
		END

        -- Force AWW policies to reload in mpd for openbox
        if @p_source_key = 1
		BEGIN
			select distinct rtrim(PolicyNumber) as PolicyNumber
			into #aww_ob
			from EDW_Staging.dbo.STG_CBE_AWW
			where source = 'OPENBOX'
		END

        if @p_source_key = 1
		BEGIN
			update cmp
			set load_into_mpd = 1
			FROM EDW_PREPROD.cognos.map_policy cmp
			INNER JOIN EDW_PREPROD.cognos.ATT_PLCY al45 ON cmp.MSTR_PLCY_CD collate database_default = al45.MSTR_PLCY_CD and al45.end_date = '12/31/9999'
			INNER JOIN #aww_ob aww on al45.plcy_nbr = aww.PolicyNumber 
			where cmp.source_key = 1 and cmp.end_date = '12/31/9999'
		END

        if @p_source_key = 3
		BEGIN
			update EDW_PREPROD.cognos.map_policy
			set load_into_mpd = 1
			where source_key = 3
			and MSTR_PLCY_CD in (SELECT DISTINCT 'D' + CASE   WHEN  LEN(subid) < 6 THEN  REPLICATE('0',6-LEN(subid)) + subid ELSE  subid END AS subid FROM  SRC_DRW_DB.dbo.V_EDW_SUBMISSION_delta)
			and end_date = '12/31/9999'
		END

        if @p_source_key = 3
		BEGIN
			update EDW_PREPROD.cognos.map_policy
			set load_into_mpd = 1
			where source_key = 3
			and MSTR_PLCY_CD like 'DCLM%'
			and end_date = '12/31/9999'
		END

        if @p_source_key = 3
		BEGIN
			update cmp
			set load_into_mpd = 1
			FROM EDW_PREPROD.cognos.map_policy cmp
			INNER JOIN EDW_PREPROD.cognos.ATT_PLCY al45 ON cmp.MSTR_PLCY_CD collate database_default = al45.OLD_BE_ID and al45.end_date = '12/31/9999'
			INNER JOIN SRC_DRW_DB.dbo.V_MASTER_AFFILIATE aww on al45.DR_SUBMISSIONID = aww.SUBID
			where cmp.source_key = 3 and cmp.end_date = '12/31/9999'
		END

        TRUNCATE TABLE EDW_PREPROD..mpd_to_be_deleted

        INSERT  INTO EDW_PREPROD..mpd_to_be_deleted
                SELECT	DISTINCT
                        policy_level ,
                        old_be_id AS be_id
                FROM    EDW_PREPROD.cognos.map_policy
                WHERE   load_into_mpd = 1
                        AND source_key = @p_source_key;
    
        DELETE  EDW_PREPROD..MAP_POLICY_DIRECT
        WHERE   BE_ID IN ( SELECT   be_id
                           FROM     EDW_PREPROD..mpd_to_be_deleted );

        DELETE  EDW_PREPROD..MAP_POLICY_RI
        WHERE   BE_ID IN ( SELECT   be_id
                           FROM     EDW_PREPROD..mpd_to_be_deleted )

        if @p_source_key = 3
		BEGIN
			DELETE FROM EDW_PREPROD.dbo.MAP_POLICY_DIRECT WHERE be_id IN ( 
				SELECT DISTINCT delta.be_id 
						FROM (
								SELECT  
													al1.BE_ID AS BE_ID
											FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT al1
													INNER JOIN EDW_PREPROD.cognos.ATT_PLCY al45 ON al1.PLCY = al45.OLD_BE_ID
											WHERE   al1.policy_source = 'DRAGON' and al45.DR_SUBMISSIONID in (SELECT distinct SUBID FROM SRC_DRW_DB.dbo.V_EDW_SUBMISSION_delta)
										 
													 UNION
								SELECT  
													al1.BE_ID AS BE_ID
											FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT al1
											WHERE   al1.policy_source = 'DRAGON' and al1.be_id like '%CLM%'
							) delta
					)
		END

        if @p_source_key = 1
		BEGIN
			DELETE FROM EDW_PREPROD.cognos.map_policy WHERE source_key = 1 AND old_be_id COLLATE DATABASE_DEFAULT IN (SELECT CoverageCode FROM EDW_Staging.openbox.InactiveCoverage)
			DELETE FROM EDW_PREPROD.cognos.ATT_COV WHERE source_key = 1 AND old_be_id COLLATE DATABASE_DEFAULT IN (SELECT CoverageCode FROM EDW_Staging.openbox.InactiveCoverage)
			DELETE FROM EDW_PREPROD.dbo.ATT_COV_EDW WHERE be_id COLLATE DATABASE_DEFAULT IN (SELECT CoverageCode FROM EDW_Staging.openbox.InactiveCoverage)
			DELETE FROM EDW_PREPROD.dbo.MAP_POLICY_DIRECT WHERE policy_source = 'OPENBOX' AND be_id COLLATE DATABASE_DEFAULT IN (SELECT CoverageCode FROM EDW_Staging.openbox.InactiveCoverage)
		END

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

