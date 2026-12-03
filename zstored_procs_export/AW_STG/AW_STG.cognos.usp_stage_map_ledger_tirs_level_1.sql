-- Database: AW_STG
-- Schema: cognos
-- Procedure: usp_stage_map_ledger_tirs_level_1


--EXEC cognos.[usp_stage_map_ledger_tirs_level_1]
--SELECT top 1000 * FROM cognos.[map_ledger]

CREATE PROCEDURE cognos.[usp_stage_map_ledger_tirs_level_1]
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

        TRUNCATE TABLE cognos.map_ledger;

        DECLARE @run_date AS DATETIME  = GETDATE();
 
        INSERT  INTO cognos.[map_ledger]
                ( ledger_level ,
                  [be_id] ,
                  [START_DATE] ,
                  [END_DATE] ,
	                [RECON],
	                [RECON_NAME],
	                [RECON_CD],
	                [LIRMA_REF_NBR],
	                [UW_YR],
	                [BOOK_ITEM],
	                [AUTO_MTCH_INDIC],
	                [TRTY_CERT_NBR],
	                [BILL_COMP],
	                [BILL_COMP_NAME],
	                [BILL_COMP_CD],
	                [TIRS_CASH_ASSM_CEDED],
	                [TIRS_CASH_ASSM_CEDED_NAME],
	                [TIRS_CASH_ASSM_CEDED_CD],
	                [TIRS_CASH_BRNCH],
	                [TIRS_CASH_BRNCH_NAME],
	                [TIRS_CASH_BRNCH_CD],
	                [ENTR_TYP],
	                [ENTR_TYP_NAME],
	                [ENTR_TYP_CD],
	                [BUS_TYP],
	                [BUS_TYP_NAME],
	                [BUS_TYP_CD],
	                [PYMNT_TYP],
	                [PYMNT_TYP_NAME],
	                [PYMNT_TYP_CD],
	                [ALLOC_TYP],
	                [ALLOC_TYP_NAME],
	                [ALLOC_TYP_CD],
	                [LEDGER],
	                [LEDGER_NAME],
	                [LEDGER_CD],
	                [PYMNT_JRNL_DT],
	                [CASH_PRD],
	                [REM],
	                [EXT_REF_NBR],
	                [TIRS_CASH_TCH_ID],
	                [AMT],
	                [CTRD_ID],
	                [BOOK_DEPT],
	                [CRTD_DT],
	                [PYMNT_NBR],
	                [TIRS_CASH_TCH_DT]
                  ,source_key
                )

                SELECT  DISTINCT 1 AS ledger_level ,
                        ar.old_be_id AS be_id ,
                        ar.start_date AS START_DATE ,
                        '12/31/9999' AS END_DATE ,
                        ar.old_be_id AS RECON ,
                        ar.BE_NAME AS RECON_NAME ,
                        r.RECON_CD ,
	                      ar.LIRMA_REF_NBR ,
	                      ar.UW_YR ,
	                      ar.BOOK_ITEM ,
	                      ar.AUTO_MTCH_INDIC ,
	                      ar.TRTY_CERT_NBR,
                       bc.old_be_id AS BILL_COMP,
                       bc.be_name AS BILL_COMP_NAME,
                       r.BILL_COMP_CD AS BILL_COMP_CD,
						  ac.old_be_id AS TIRS_CASH_ASSM_CEDED,
						  ac.BE_NAME AS TIRS_CASH_ASSM_CEDED_NAME,
						  l.ASSM_CEDED_CD AS TIRS_CASH_ASSM_CEDED_CD, 
	                      tcb.old_BE_ID AS TIRS_CASH_BRNCH,
	                      tcb.BE_NAME AS TIRS_CASH_BRNCH_NAME,
	                      r.BRNCH_CD AS TIRS_CASH_BRNCH_CD,
                        et.old_be_id AS ENTR_TYP,
	                      et.BE_NAME AS ENTR_TYP_NAME,
	                      r.ENTR_TYP_CD AS ENTR_TYP_CD,
						ab.old_be_id AS BUS_TYP,
						ab.BE_NAME AS BUS_TYP_NAME,
						l.BUS_TYP_CD AS BUS_TYP_CD,  
                        pt.old_be_id AS PYMNT_TYP,
                        pt.BE_NAME AS PYMNT_TYP_NAME,
                        r.pymnt_typ_cd AS PYMNT_TYP_CD,
                        at.old_be_id AS ALLOC_TYP,
                        at.BE_NAME AS ALLOC_TYP_NAME,
	                      r.ALLOC_TYP_CD AS ALLOC_TYP_CD,
                        al.old_be_id AS LEDGER,
                        al.BE_NAME AS LEDGER_NAME,
	                      r.LEDGER_CD AS LEDGER_CD,
	                      l.PYMNT_JRNL_DT,
	                      l.CASH_PRD,
	                      l.REM,
	                      l.EXT_REF_NBR,
	                      l.TIRS_CASH_TCH_ID,
	                      l.AMT,
	                      l.CRTD_ID,
	                      l.BOOK_DEPT,
	                      l.CRTD_DT,
	                      l.PYMNT_NBR,
	                      l.TIRS_CASH_TCH_DT,
                       4 AS source_key  -- tirs
            FROM edw_staging.tirs.recon r

            LEFT JOIN edw_staging.tirs.ledger l
            ON r.LEDGER_CD = l.LEDGER_CD

            JOIN EDW_PREPROD.cognos.ATT_RECON ar
             ON ar.RECON_CD = r.RECON_CD
             AND ar.end_date > @run_date
             AND ar.start_date <= @run_date

            LEFT JOIN EDW_PREPROD.cognos.att_bill_company bc
            ON r.BILL_COMP_CD = bc.BILL_COMPANY_CD
             AND bc.end_date > @run_date
             AND bc.start_date <= @run_date

            LEFT JOIN EDW_PREPROD.cognos.ATT_TIRS_CASH_BRNCH tcb
            ON r.BRNCH_CD = tcb.TIRS_CASH_BRNCH_CD
             AND tcb.end_date > @run_date
             AND tcb.start_date <= @run_date

            LEFT JOIN EDW_PREPROD.cognos.ATT_ENTR_TYP et
            ON r.ENTR_TYP_CD = et.ENTR_TYP_CD
             AND et.end_date > @run_date
             AND et.start_date <= @run_date

            LEFT JOIN EDW_PREPROD.cognos.ATT_PYMNT_TYP pt
            ON r.pymnt_typ_cd = pt.pymnt_typ_cd
             AND pt.end_date > @run_date
             AND pt.start_date <= @run_date

            LEFT JOIN EDW_PREPROD.cognos.ATT_ALLOC_TYP at
            ON r.ALLOC_TYP_CD = at.ALLOC_TYP_CD
             AND at.end_date > @run_date
             AND at.start_date <= @run_date

            LEFT JOIN EDW_PREPROD.cognos.ATT_LEDGER al
            ON r.LEDGER_CD = al.LEDGER_CD
             AND al.end_date > @run_date
             AND al.start_date <= @run_date
			 
            LEFT JOIN EDW_PREPROD.cognos.ATT_TIRS_CASH_ASSM_CEDED ac  
            ON isnull(l.ASSM_CEDED_CD,'Not classified at this level') = ac.TIRS_CASH_ASSM_CEDED_CD
             AND ac.end_date > @run_date
             AND ac.start_date <= @run_date
			 
            LEFT JOIN EDW_PREPROD.cognos.att_bus_typ ab  
            ON isnull(l.BUS_TYP_CD,'Not classified at this level') = ab.BUS_TYP_CD
             AND ab.end_date > @run_date
             AND ab.start_date <= @run_date

---------------------------
---  Set hash_value
---------------------------

            UPDATE  AW_STG.cognos.map_ledger
            SET     hash_value = HASHBYTES('SHA1',
	                + ISNULL(RTRIM(RECON), '')
	                + ISNULL(RTRIM(RECON_NAME), '')
	                + ISNULL(RTRIM(RECON_CD), '')
	                + ISNULL(RTRIM(LIRMA_REF_NBR), '')
	                + ISNULL(RTRIM(UW_YR), '')
	                + ISNULL(RTRIM(BOOK_ITEM), '')
	                + ISNULL(RTRIM(AUTO_MTCH_INDIC), '')
	                + ISNULL(RTRIM(TRTY_CERT_NBR), '')
	                + ISNULL(RTRIM(BILL_COMP), '')
	                + ISNULL(RTRIM(BILL_COMP_NAME), '')
	                + ISNULL(RTRIM(BILL_COMP_CD), '')
	                + ISNULL(RTRIM(TIRS_CASH_ASSM_CEDED), '')
	                + ISNULL(RTRIM(TIRS_CASH_ASSM_CEDED_NAME), '')
	                + ISNULL(RTRIM(TIRS_CASH_ASSM_CEDED_CD), '')
	                + ISNULL(RTRIM(TIRS_CASH_BRNCH), '')
	                + ISNULL(RTRIM(TIRS_CASH_BRNCH_NAME), '')
	                + ISNULL(RTRIM(TIRS_CASH_BRNCH_CD), '')
	                + ISNULL(RTRIM(ENTR_TYP), '')
	                + ISNULL(RTRIM(ENTR_TYP_NAME), '')
	                + ISNULL(RTRIM(ENTR_TYP_CD), '')
	                + ISNULL(RTRIM(BUS_TYP), '')
	                + ISNULL(RTRIM(BUS_TYP_NAME), '')
	                + ISNULL(RTRIM(BUS_TYP_CD), '')
	                + ISNULL(RTRIM(PYMNT_TYP), '')
	                + ISNULL(RTRIM(PYMNT_TYP_NAME), '')
	                + ISNULL(RTRIM(PYMNT_TYP_CD), '')
	                + ISNULL(RTRIM(ALLOC_TYP), '')
	                + ISNULL(RTRIM(ALLOC_TYP_NAME), '')
	                + ISNULL(RTRIM(ALLOC_TYP_CD), '')
	                + ISNULL(RTRIM(LEDGER), '')
	                + ISNULL(RTRIM(LEDGER_NAME), '')
	                + ISNULL(RTRIM(LEDGER_CD), '')
	                + ISNULL(RTRIM(PYMNT_JRNL_DT), '')
	                + ISNULL(RTRIM(CASH_PRD), '')
	                + ISNULL(RTRIM(REM), '')
	                + ISNULL(RTRIM(EXT_REF_NBR), '')
	                + ISNULL(RTRIM(TIRS_CASH_TCH_ID), '')
	                + ISNULL(RTRIM(AMT), '')
	                + ISNULL(RTRIM(CTRD_ID), '')
	                + ISNULL(RTRIM(BOOK_DEPT), '')
	                + ISNULL(RTRIM(CRTD_DT), '')
	                + ISNULL(RTRIM(PYMNT_NBR), '')
	                + ISNULL(RTRIM(TIRS_CASH_TCH_DT), ''))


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



