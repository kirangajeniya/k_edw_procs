-- Database: EDW_Staging
-- Schema: premium_hk
-- Procedure: usp_load_authorizedby


CREATE PROCEDURE premium_hk.usp_load_authorizedby
AS
BEGIN
	
	SET NOCOUNT ON;

DECLARE @vs_process_name VARCHAR(100),
        @vn_last_processed_event_id BIGINT,
        @vn_max_event_id BIGINT,
        @vdt_process_start_datetime DATETIME,
        @vdt_process_end_datetime DATETIME,
        @vn_rows_processed BIGINT,
        @vdt_data_datetime DATETIME,
        @vs_user_message VARCHAR(8000),
        @vn_error INT,
        @vn_error_severity INT,
        @vn_error_state INT,
        @vs_object_name VARCHAR(50);

SET @vn_error = 0;
SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID);
SET @vn_rows_processed = 0;
SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

BEGIN TRY



	TRUNCATE TABLE Edw_staging.premium_hk.authorizedby;

    BEGIN TRANSACTION;

	INSERT INTO Edw_staging.premium_hk.authorizedby (AUTH_BY_CD,
	                          AUTH_BY_NAME)
	
	SELECT   
    DISTINCT AUTH_BY_CD,
            AUTH_BY_NAME
	FROM (


	SELECT   
			DISTINCT 'PHK'+cl3.relid AS AUTH_BY_CD,
					ISNULL(premium_user_name, cl3.relid) AS AUTH_BY_NAME
			FROM  
			AW_SRC.premium_hongkong.clm200_delta AS cl3
			LEFT JOIN DM_DataStandard.premium.User_List_Hongkong LUM
			ON SUBSTRING(LUM.login_id,3,10) = cl3.relid
		   WHERE      ISNULL(cl3.relid, '') <> ''
		   AND cl3.archived =0  

		 	   

	UNION ALL
			SELECT   
			DISTINCT 'PHK'+cr.entid AS AUTH_BY_CD,
					ISNULL(premium_user_name, cr.entid) AS AUTH_BY_NAME
			FROM  
			AW_SRC.premium_hongkong.clm131_delta AS cr
			LEFT JOIN DM_DataStandard.premium.User_List_Hongkong LUM
			ON SUBSTRING(LUM.login_id,3,10) = cr.entid
		   WHERE      ISNULL(cr.entid, '') <> ''
		   AND      EXISTS (   SELECT 1
								 FROM AW_SRC.Premium_hongkong.clm100_delta AS c
								 INNER JOIN EDW_Staging.premium_hk.policy_postacquisition pp
								 ON pp.policy = c.policy AND c.rencnt = pp.rencnt
								WHERE c.claim = cr.claim
								AND c.archived = 0)
			AND cr.archived =0  

	UNION ALL

	SELECT   
			DISTINCT 'PHK'+cr.entid AS AUTH_BY_CD,
					ISNULL(premium_user_name, cr.entid) AS AUTH_BY_NAME
			FROM  
			AW_SRC.premium_hongkong.clm130_delta AS cr
			LEFT JOIN DM_DataStandard.premium.User_List_Hongkong LUM
			ON SUBSTRING(LUM.login_id,3,10) = cr.entid
		   WHERE      ISNULL(cr.entid, '') <> ''
		   AND      EXISTS (   SELECT 1
								 FROM AW_SRC.Premium_hongkong.clm100_delta AS c
								 INNER JOIN EDW_Staging.premium_hk.policy_postacquisition pp
								 ON pp.policy = c.policy AND c.rencnt = pp.rencnt
								WHERE c.claim = cr.claim
								AND c.archived = 0)
			AND cr.archived =0  
	 
	 UNION ALL

		SELECT   
		DISTINCT 'PHK'+cr.entid AS AUTH_BY_CD,
				ISNULL(premium_user_name, cr.entid) AS AUTH_BY_NAME
		FROM  
		AW_SRC.premium_hongkong.clm301_delta AS cr
		LEFT JOIN DM_DataStandard.premium.User_List_Hongkong LUM
		ON SUBSTRING(LUM.login_id,3,10) = cr.entid
		WHERE      ISNULL(cr.entid, '') <> ''
		AND      EXISTS (   SELECT 1
								FROM AW_SRC.Premium_hongkong.clm100_delta AS c
								INNER JOIN EDW_Staging.premium_hk.policy_postacquisition pp
								ON pp.policy = c.policy AND c.rencnt = pp.rencnt
							WHERE c.claim = cr.claim
							AND c.archived = 0)
		AND cr.archived =0  
	) t 
	WHERE  NOT EXISTS (SELECT 1 FROM EDW_STAGING.premium_hk.authorizedby a  WHERE t.AUTH_BY_CD= a.AUTH_BY_CD)

    SET @vn_rows_processed = ROWCOUNT_BIG();


    /*Gather info for etl_controller*/

    SET @vn_last_processed_event_id = SCOPE_IDENTITY();
    SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
    SELECT @vn_max_event_id = ISNULL(@vn_last_processed_event_id, @vn_max_event_id);

    SELECT @vdt_data_datetime =
    (
        SELECT sql_date FROM ETL.dbo.day WHERE today = 1
    );

    /*Update etl_controller:*/

    EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
                                       @pn_rows_processed = @vn_rows_processed,
                                       @pdt_data_datetime = @vdt_data_datetime,
                                       @pdt_process_start_datetime = @vdt_process_start_datetime,
                                       @pdt_process_end_datetime = @vdt_process_end_datetime,
                                       @pn_error_number = @vn_error,
                                       @ps_comment = NULL,
                                       @pn_max_processed_event_id = @vn_max_event_id;

    COMMIT TRANSACTION;

END TRY
BEGIN CATCH

    IF @@TRANCOUNT > 0
    BEGIN
        ROLLBACK TRANSACTION;
    END;

    SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

    SET @vs_user_message
        = 'Error: Loading table_name between ' + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
          + CAST(@vn_max_event_id AS VARCHAR) + '.';

    /*Update etl_controller:*/

    EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
                                       @pn_rows_processed = @vn_rows_processed,
                                       @pdt_process_start_datetime = @vdt_process_start_datetime,
                                       @pdt_data_datetime = @vdt_data_datetime,
                                       @pdt_process_end_datetime = @vdt_process_end_datetime,
                                       @pn_error_number = @vn_error,
                                       @ps_comment = @vs_user_message,
                                       @pn_max_processed_event_id = @vn_max_event_id;

    /*Log error in error_log table */

    EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
                                  @object_name = @vs_object_name,
                                  @user_message = @vs_user_message,
                                  @status = 0,
                                  @remedy = 'Contact EDW team';

    /*Raise error to SQL Agent*/

    SET @vs_user_message = ERROR_MESSAGE();
    SET @vn_error_severity = ERROR_SEVERITY();
    SET @vn_error_state = ERROR_STATE();

    RAISERROR(@vs_user_message, @vn_error_severity, @vn_error_state);

END CATCH;

END
