-- Database: EDW_PREPROD
-- Schema: rekey
-- Procedure: usp_load_cognos_att_plcy_sect_from_dbo


CREATE PROCEDURE rekey.usp_load_cognos_att_plcy_sect_from_dbo
AS

    SET NOCOUNT ON;
    SET ANSI_WARNINGS OFF;

    DECLARE @v_process_name VARCHAR(100),
        @v_last_processed_event_id BIGINT,
        @v_max_event_id BIGINT,
        @v_process_start_datetime DATETIME,
        @v_process_end_datetime DATETIME,
        @v_data_datetime DATETIME,
        @v_rows_processed BIGINT,
        @v_user_message VARCHAR(8000),
        @v_error INT,
        @v_error_severity INT,
        @v_error_state INT,
        @v_object_name VARCHAR(50);

    SET @v_error = 0;
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID);

    SET @v_process_start_datetime = CURRENT_TIMESTAMP;

    BEGIN

        BEGIN TRY

            BEGIN TRANSACTION;

  /* DELETE SAME RECORDS FROM edw_preprod.cognos.att_mstr_plcy */
	DELETE plcy--SELECT count(1) 
	FROM  edw_preprod.cognos.att_mstr_plcy plcy
	INNER JOIN rekey.cognos_att_plcy_sect_Genius rekey
		ON plcy.BE_ID = rekey.BE_ID
	WHERE plcy.source_key = 2
		AND rekey.END_DATE = '9999-12-31 00:00:00.000'

  /* EXPIRE OLD GENIUS DATA */
	UPDATE plcy_sect
  SET END_DATE = @v_process_start_datetime--SELECT count(1) 
	FROM  edw_preprod.cognos.att_plcy_sect plcy_sect
	INNER JOIN rekey.cognos_att_plcy_sect_Genius rekey
	   ON plcy_sect.att_plcy_sect_key =rekey.att_plcy_sect_key
	WHERE plcy_sect.source_key = 2
	  AND plcy_sect.END_DATE = '9999-12-31 00:00:00.000'


	DECLARE @RowNumberSeed int
	SELECT @RowNumberSeed = MAX(be_id) FROM edw_preprod.cognos.att_plcy_sect
	/* ISERT INT NEW GENIUS DATA */
	INSERT INTO edw_preprod.cognos.att_plcy_sect
	(
	  be_id,  -- need to provide a value for this?
	  plcy_sect_cd,
	  be_name,
	  mstr_plcy_cd,
	  sect_type,
	  sect_stat,
	  start_Date,
	  source_key,
	  hash_value,
	  old_be_id
	)

    SELECT  --9999 AS att_plcy_sect_key,  --debug
            --ISNULL(BE_ID, ROW_NUMBER() OVER ( ORDER BY row_key )) AS BE_ID,  -- how are we getting a unique row number here?
            (@RowNumberSeed + ROW_NUMBER() OVER ( ORDER BY row_key )) AS BE_ID,
            BE_CD ,
            BE_NAME ,
            mstr_plcy_cd,
            SECT_TYPE,
			      SECT_STAT,
			      SECT_ST_DT,
            source_key,
            SUBSTRING(master.dbo.fn_varbintohexstr(HASHBYTES('SHA1',
                                                             ( be_name
                                                              + CAST(ISNULL(SECT_STAT,  0) AS VARCHAR(255))
                                                              + CAST(ISNULL(SECT_TYPE,  0) AS VARCHAR(255))
                                                              + CAST(ISNULL(mstr_plcy_cd, 0) AS VARCHAR(255))    
															   + CAST(ISNULL(SECT_ST_DT, 0) AS VARCHAR(255))                                                          
															 ))), 3, 32) AS hash_value,
                               old_be_id
    FROM    ( SELECT    DISTINCT
                        s.be_id AS BE_ID ,
                        s.plcy_sect_cd AS row_key,
						CAST(s.PLCY_SECT_CD AS VARCHAR(50)) AS BE_CD,
						CAST(s.BE_NAME AS VARCHAR(255)) AS BE_NAME,
						s.SECT_STAT,
						s.SECT_TYPE,
						s.start_Date AS SECT_ST_DT,
						--s.PLCY_CD AS mstr_plcy_cd,
            Substring(s.plcy_sect_cd, 1, (len(s.plcy_sect_cd) - 2)) AS mstr_plcy_cd,

						2 AS source_key,
            s.be_id AS old_be_id
            FROM edw_preprod.dbo.att_plcy_sect_EDW s
              --FROM      AW_STG.kalido.ATT_PLCY_SECT s
                        --LEFT JOIN EDW_PREPROD.cognos.att_plcy_sect tt ON s.PLCY_SECT_CD collate database_default = tt.plcy_sect_cd
                        --                                      AND tt.end_date = '9999-12-31'
															         --                       AND tt.source_key = 2
                                WHERE 1 = 1
                                AND s.be_id NOT IN (SELECT old_be_id FROM edw_preprod.cognos.att_plcy_sect WHERE source_key = 2 AND END_DATE = '9999-12-31 00:00:00.000')
--AND ISNUMERIC(s.PLCY_SECT_CD) = 1
AND s.PLCY_SECT_CD NOT LIKE 'D%'
--AND s.plcy_sect_cd NOT LIKE '%L%'
AND s.plcy_sect_cd NOT LIKE '%/%'
AND s.plcy_sect_cd NOT LIKE 'RI%'
and s.plcy_sect_cd <> '$NOOID'
and s.plcy_sect_cd <> 'Not classified at this level'
and s.plcy_sect_cd not like 'H%'
and s.plcy_sect_cd not like 'L%'
and s.plcy_sect_cd not like '%[_]%'
and s.SECT_TYPE <> '-9999'
                                AND s.END_DATE = '9999-12-31 00:00:00.000'
 --AND s.PLCY_SECT_CD = '50698700701'
             ) source_data
			 order by 2;   
		/*Update etl_controller:*/

				--EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
				--	@pn_rows_processed = @v_rows_processed,
				--	@pdt_data_datetime = @v_data_datetime,
				--	@pdt_process_start_datetime = @v_process_start_datetime,
				--	@pdt_process_end_datetime = @v_process_end_datetime,
				--	@pn_error_number = @v_error,
				--	@ps_comment = NULL,
				--	@pn_max_processed_event_id = @v_max_event_id;


				COMMIT TRANSACTION;

        END TRY
        BEGIN CATCH

            IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION;
            END;

            SET @v_process_end_datetime = CURRENT_TIMESTAMP;

            SET @v_user_message
                = 'Error: Loading Rekey cognos.att_clm error msg: ' +ERROR_MESSAGE();

            /*Update etl_controller:*/

            --EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
            --    @pn_rows_processed = @v_rows_processed,
            --    @pdt_process_start_datetime = @v_process_start_datetime,
            --    @pdt_data_datetime = @v_data_datetime,
            --    @pdt_process_end_datetime = @v_process_end_datetime,
            --    @pn_error_number = @v_error,
            --    @ps_comment = @v_user_message,
            --    @pn_max_processed_event_id = @v_max_event_id;

            /*Log error in error_log table */

            EXEC ETL.dbo.insert_error_log @process_name = @v_process_name,
                @object_name = @v_object_name,
                @user_message = @v_user_message,
                @status = 0,
                @remedy = 'Contact EDW team';

            /*Raise error to SQL Agent*/

            SET @v_user_message = ERROR_MESSAGE();
            SET @v_error_severity = ERROR_SEVERITY();
            SET @v_error_state = ERROR_STATE();

            RAISERROR(@v_user_message, @v_error_severity, @v_error_state);

        END CATCH;

    END;