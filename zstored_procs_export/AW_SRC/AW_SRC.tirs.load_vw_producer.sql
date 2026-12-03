-- Database: AW_SRC
-- Schema: tirs
-- Procedure: load_vw_producer


CREATE PROC [tirs].[load_vw_producer]

/*
-- Author: 			N Reilly
-- Date:			Mar 15 2011 
-- Description: 	Loads AW_SRC.tirs.trty_master

-- 2014-07-01 kbroderi  Added DISTINCT to SRC SELECT statment to prevent
--						errors caused by duplicate records.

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
    SET @v_process_name = 'load_vw_producer'
    SET @v_source_name = 'AW_STG.tirs.vw_producer'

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

        MERGE AW_SRC.tirs.vw_producer dest
            USING 
                ( SELECT DISTINCT addr_1 ,
        addr_2 ,
        addr_3 ,
        aig_flg ,
        auth_flg ,
        br_no ,
        brkr_pseudonym ,
        city ,
        comments ,
        country ,
        create_dt ,
        create_id ,
        full_nm ,
        insolvency_cd ,
        macola_vendor_no ,
        naic_no ,
        parent_key ,
        prod_br_key ,
        prod_comments ,
        prod_key ,
        prod_no ,
        state ,
        status_flg ,
        stop_pymt_cd ,
        stop_pymt_flg ,
        sun_vend_no_wire ,
        tax_id ,
        telephone ,
        trty_or_fac_flg ,
        type_flg ,
        umr_brkr_cd ,
        us_flg ,
        zip_cd ,
        headquarters_flg
		FROM      aw_stg.tirs.vw_producer
                ) AS src
            ON dest.prod_br_key= src.prod_br_key and dest.prod_key = src.prod_key
            WHEN NOT MATCHED 
                THEN INSERT (
                              addr_1 ,
        addr_2 ,
        addr_3 ,
        aig_flg ,
        auth_flg ,
        br_no ,
        brkr_pseudonym ,
        city ,
        comments ,
        country ,
        create_dt ,
        create_id ,
        full_nm ,
        insolvency_cd ,
        macola_vendor_no ,
        naic_no ,
        parent_key ,
        prod_br_key ,
        prod_comments ,
        prod_key ,
        prod_no ,
        state ,
        status_flg ,
        stop_pymt_cd ,
        stop_pymt_flg ,
        sun_vend_no_wire ,
        tax_id ,
        telephone ,
        trty_or_fac_flg ,
        type_flg ,
        umr_brkr_cd ,
        us_flg ,
        zip_cd ,
        headquarters_flg)
                    VALUES  ( src.addr_1 ,
        src.addr_2 ,
        src.addr_3 ,
        src.aig_flg ,
        src.auth_flg ,
        src.br_no ,
        src.brkr_pseudonym ,
        src.city ,
        src.comments ,
        src.country ,
        src.create_dt ,
        src.create_id ,
        src.full_nm ,
        src.insolvency_cd ,
        src.macola_vendor_no ,
        src.naic_no ,
        src.parent_key ,
        src.prod_br_key ,
        src.prod_comments ,
        src.prod_key ,
        src.prod_no ,
        src.state ,
        src.status_flg ,
        src.stop_pymt_cd ,
        src.stop_pymt_flg ,
        src.sun_vend_no_wire ,
        src.tax_id ,
        src.telephone ,
        src.trty_or_fac_flg ,
        src.type_flg ,
        src.umr_brkr_cd ,
        src.us_flg ,
        src.zip_cd ,
        src.headquarters_flg 
                            )
            WHEN MATCHED 
                THEN UPDATE
                    SET     addr_1  = src.addr_1 ,
        addr_2= src.addr_2 ,
        addr_3  = src.addr_3 ,
        aig_flg= src.aig_flg ,
        auth_flg = src.auth_flg ,
        br_no  = src.br_no ,
        brkr_pseudonym = src.brkr_pseudonym ,
        city  = src.city ,
        comments = src.comments ,
        country  = src.country ,
        create_dt  = src.create_dt ,
        create_id = src.create_id ,
        full_nm  = src.full_nm ,
        insolvency_cd = src.insolvency_cd ,
        macola_vendor_no = src.macola_vendor_no ,
        naic_no  = src.naic_no ,
        parent_key  = src.parent_key ,
        prod_comments  = src.prod_comments ,
        prod_no = src.prod_no ,
        state = src.state ,
        status_flg = src.status_flg ,
        stop_pymt_cd = src.stop_pymt_cd ,
        stop_pymt_flg  = src.stop_pymt_flg ,
        sun_vend_no_wire  = src.sun_vend_no_wire ,
        tax_id = src.tax_id ,
        telephone = src.telephone ,
        trty_or_fac_flg = src.trty_or_fac_flg ,
        type_flg=src.type_flg ,
        umr_brkr_cd = src.umr_brkr_cd ,
        us_flg = src.us_flg ,
        zip_cd = src.zip_cd ,
        headquarters_flg= src.headquarters_flg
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
            ROLLBACK TRANSACTION;

/*Update etl_controller:*/
        SET @v_process_end_datetime = CURRENT_TIMESTAMP
        SET @v_error = ERROR_NUMBER()
        SET @v_error_severity = ERROR_SEVERITY();
        SET @v_error_state = ERROR_STATE();

        SET @v_user_message = 'Error: Loading ' + @v_process_name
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
        EXEC etl.dbo.insert_error_log @process_name = @v_process_name,
            @user_message = @v_user_message, @status = 0,
            @remedy = 'Contact DB-DW'

/*Raise error to SQL Agent*/
        SET @v_user_message = @v_user_message + ERROR_MESSAGE();
        RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

    END CATCH



