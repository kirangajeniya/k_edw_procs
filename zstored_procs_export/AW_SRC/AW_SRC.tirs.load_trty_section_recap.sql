-- Database: AW_SRC
-- Schema: tirs
-- Procedure: load_trty_section_recap

CREATE PROC tirs.load_trty_section_recap

/*
-- Author: 			N Reilly
-- Date:			Mar 15 2011 
-- Description: 	Loads AW_SRC.tirs.trty_section_recap
-- 02/04/2016	Robert Mc Gonigle  Updated MERGE as touch_dt is unreliable
--                               and doesn't account for deletions at source.
--                               AccuRev 1918. INC0263702, CCB #6271.
*/

AS

  SET NOCOUNT ON
  SET XACT_ABORT ON

  DECLARE @v_process_name VARCHAR(100) ,
  @v_source_name VARCHAR(75) ,
  @v_last_processed_event_id BIGINT ,
  @v_max_event_id BIGINT ,
  @v_checkpoint BIGINT ,
  @v_process_start_datetime DATETIME ,
  @v_process_end_datetime DATETIME ,
  @v_rows_processed BIGINT ,
  @v_data_datetime DATETIME ,
  @v_user_message VARCHAR(8000) ,
  @v_error INT ,
  @v_error_severity INT ,
  @v_error_state INT 

  SET @v_error = 0
  SET @v_process_name = 'load_trty_section_recap'
  SET @v_source_name = 'AW_STG.tirs.trty_section_recap'

  SET @v_rows_processed = 0
  SET @v_process_start_datetime = CURRENT_TIMESTAMP

  SELECT  @v_max_event_id = max_processed_event_id
  FROM    etl.dbo.etl_controller
  WHERE   process_name = @v_process_name

  SELECT  @v_data_datetime = data_datetime
  FROM    etl.dbo.etl_controller
  WHERE   destination_table = @v_source_name

  BEGIN TRY
  BEGIN TRANSACTION

  MERGE AW_SRC.tirs.trty_section_recap dest

	USING
                ( SELECT    trty_key ,
                            section_key ,
                            trc_estim_prem_us ,
                            trc_limit_us ,
                            retention_us ,
                            lmt_amt_us ,
                            subject_amt_us ,
                            pml_amt_us ,
                            trc_pml_amt_us ,
                            estim_prem_amt_us ,
                            lob_desc ,
                            status_flg ,
                            SUBSTRING(master.dbo.fn_varbintohexstr(HASHBYTES('SHA1',
                                                              ( ISNULL(CAST(section_key AS VARCHAR(20)),
                                                              'NULL')
                                                              + ISNULL(CAST(trc_estim_prem_us AS VARCHAR(20)),
                                                              'NULL')
                                                              + ISNULL(CAST(trc_limit_us AS VARCHAR(20)),
                                                              'NULL')
                                                              + ISNULL(CAST(status_flg AS VARCHAR(20)),
                                                              'NULL')
                                                              + ISNULL(CAST(retention_us AS VARCHAR(20)),
                                                              'NULL')                                                                 
                                                              + ISNULL(CAST(lmt_amt_us AS VARCHAR(20)),
                                                              'NULL')                                                                  
                                                              + ISNULL(CAST(subject_amt_us AS VARCHAR(20)),
                                                              'NULL')                                                              
                                                              + ISNULL(CAST(pml_amt_us AS VARCHAR(20)),
                                                              'NULL')
                                                              + ISNULL(CAST(trc_pml_amt_us AS VARCHAR(20)),
                                                              'NULL')
                                                              + ISNULL(CAST(estim_prem_amt_us AS VARCHAR(20)),
                                                              'NULL')
                                                              + ISNULL(lob_desc,
                                                              'NULL')
                                                              + ISNULL(CAST(status_flg AS VARCHAR(20)),
                                                              'NULL')
                                         ))), 3,
                                      32) AS hash_value
                  FROM      aw_stg.tirs.trty_section_recap
                ) AS src
            ON dest.trty_key = src.trty_key
            AND dest.section_key = src.section_key
            WHEN NOT MATCHED 
                THEN INSERT (
                              trty_key ,
                              section_key ,
                              trc_estim_prem_us ,
                              trc_limit_us ,
                              status_flg ,
                              retention_us ,
                              lmt_amt_us ,
                              subject_amt_us ,
                              pml_amt_us ,
                              trc_pml_amt_us ,
                              estim_prem_amt_us ,
                              lob_desc ,
                              hash_value
		                    )
                    VALUES  ( src.trty_key ,
                              src.section_key ,
                              src.trc_estim_prem_us ,
                              src.trc_limit_us ,
                              src.status_flg ,
                              src.retention_us ,
                              src.lmt_amt_us ,
                              src.subject_amt_us ,
                              src.pml_amt_us ,
                              src.trc_pml_amt_us ,
                              src.estim_prem_amt_us ,
                              src.lob_desc ,
                              src.hash_value
                            )
            WHEN MATCHED AND ISNULL(dest.hash_value, '0') != src.hash_value
                THEN UPDATE
                    SET     section_key = src.section_key ,
                            trc_estim_prem_us = src.trc_estim_prem_us ,
                            trc_limit_us = src.trc_limit_us ,
                            status_flg = src.status_flg ,
                            retention_us = src.retention_us ,
                            lmt_amt_us = src.lmt_amt_us ,
                            subject_amt_us = src.subject_amt_us ,
                            pml_amt_us = src.pml_amt_us ,
                            trc_pml_amt_us = src.trc_pml_amt_us ,
                            estim_prem_amt_us = src.estim_prem_amt_us ,
                            lob_desc = src.lob_desc ,
                            hash_value = src.hash_value
            WHEN NOT MATCHED BY SOURCE 
                THEN DELETE;
		
		
/*Collect values for the etl_contoller:*/
SET @v_rows_processed = ROWCOUNT_BIG()
        SET @v_last_processed_event_id = ISNULL(SCOPE_IDENTITY(),
                                                @v_last_processed_event_id)

SET @v_process_end_datetime = CURRENT_TIMESTAMP

SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,
	@v_max_event_id)


/*Update etl_controller:*/
EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
	@pn_rows_processed = @v_rows_processed,
	@pdt_data_datetime = @v_data_datetime,
	@pdt_process_start_datetime = @v_process_start_datetime,
	@pdt_process_end_datetime = @v_process_end_datetime,
	@pn_error_number = @v_error, @ps_comment = NULL,
	@pn_max_processed_event_id = @v_max_event_id	

	COMMIT TRANSACTION
END TRY
BEGIN CATCH
	IF @@TRANCOUNT > 0
	ROLLBACK TRANSACTION ;

/*Update etl_controller:*/
	SET @v_process_end_datetime = CURRENT_TIMESTAMP
	SET @v_error = ERROR_NUMBER()
	SET @v_error_severity = ERROR_SEVERITY() ;
	SET @v_error_state = ERROR_STATE() ;

SET @v_user_message = 'Error: Loading '  + @v_process_name
	+ ' data between event range '
	+ ISNULL(CAST(@v_data_datetime AS VARCHAR), 'NULL') + ' and '
	+ ISNULL(CAST(@v_process_end_datetime AS VARCHAR), 'NULL') + ' .'

EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
	@pn_rows_processed = @v_rows_processed,
	@pdt_process_start_datetime = @v_process_start_datetime,
	@pdt_data_datetime = @v_data_datetime,
	@pdt_process_end_datetime = @v_process_end_datetime,
	@pn_error_number = @v_error, @ps_comment = @v_user_message,
	@pn_max_processed_event_id = @v_max_event_id

/*Log error in error_log table */
	EXEC etl.dbo.insert_error_log @v_process_name = @v_process_name,
		@user_message = @v_user_message, @status = 0,
		@remedy = 'Contact DB-DW'

/*Raise error to SQL Agent*/
	SET @v_user_message = @v_user_message + ERROR_MESSAGE() ;
	RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

END CATCH

