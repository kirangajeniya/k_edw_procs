-- Database: AW_STG
-- Schema: cognos
-- Procedure: usp_stage_map_ledger_tirs_level_2


--EXEC cognos.[usp_stage_map_ledger_tirs_level_2]
--SELECT top 1000 * FROM cognos.[map_ledger] where ledger_level = 2

CREATE PROCEDURE cognos.[usp_stage_map_ledger_tirs_level_2]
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

        DELETE  FROM cognos.map_ledger
        WHERE   ledger_level = 2;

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

                --we're loading ledger only records in here as level 1, but we already have the ledger details at level 1?
                --not sure of the point of this but for now we will mimic the data in the original version of map_ledger loaded by kalido
             SELECT DISTINCT 2 AS ledger_level ,
                          al.old_be_id AS be_id ,
                          al.start_date AS START_DATE ,
                          '12/31/9999' AS END_DATE ,
                          '$NOOID' AS RECON ,
                          'Not classified at this level' AS RECON_NAME ,
                          'Not classified at this level' AS RECON_CD ,
	                        'Not classified at this level' AS LIRMA_REF_NBR ,
	                        'Not classified at this level' AS UW_YR ,
	                        'Not classified at this level' AS BOOK_ITEM ,
	                        'Not classified at this level' AS AUTO_MTCH_INDIC ,
	                        'Not classified at this level' AS TRTY_CERT_NBR

                        , COALESCE(ml.BILL_COMP, bc.old_BE_ID, '-9999') AS BILL_COMP
                        , COALESCE(ml.BILL_COMP_NAME COLLATE DATABASE_DEFAULT, bc.be_name, 'Uncoded') AS BILL_COMP_NAME
                        , l.BILL_COMP_CD AS BILL_COMP_CD

                      
	                       , COALESCE(ml.TIRS_CASH_ASSM_CEDED, '-9999') AS TIRS_CASH_ASSM_CEDED 
                         , COALESCE(ml.TIRS_CASH_ASSM_CEDED_NAME, 'Uncoded') AS TIRS_CASH_ASSM_CEDED_NAME
                         , COALESCE(ml.TIRS_CASH_ASSM_CEDED_CD, 'Uncoded') AS TIRS_CASH_ASSM_CEDED_CD

                         , COALESCE(ml.TIRS_CASH_BRNCH, tcb.old_BE_ID, '-9999') AS TIRS_CASH_BRNCH
                         , COALESCE(ml.TIRS_CASH_BRNCH_NAME COLLATE DATABASE_DEFAULT, tcb.be_name, 'Uncoded') AS TIRS_CASH_BRNCH_NAME
                         , l.BRNCH_CD AS TIRS_CASH_BRNCH_CD

                         , ml.ENTR_TYP
	                       , ml.ENTR_TYP_NAME
	                       , ml.ENTR_TYP_CD

	                       , COALESCE(ml.BUS_TYP, '-9999') AS BUS_TYP 
                         , COALESCE(ml.BUS_TYP_NAME, 'Uncoded') AS BUS_TYP_NAME
                         , COALESCE(ml.BUS_TYP_CD, 'Uncoded') AS BUS_TYP_CD

                         , COALESCE(ml.PYMNT_TYP, pt.old_BE_ID, '-9999') AS PYMNT_TYP
                         , COALESCE(ml.PYMNT_TYP_NAME COLLATE DATABASE_DEFAULT, pt.be_name, 'Uncoded') AS PYMNT_TYP_NAME
                         , l.PYMNT_TYP_CD AS PYMNT_TYP_CD

                         , '$NOOID' AS ALLOC_TYP
                         , 'Not classified at this level' AS ALLOC_TYP_NAME
                         , 'Not classified at this level' AS ALLOC_TYP_CD

                         , COALESCE(ml.LEDGER, al.old_BE_ID, '-9999') AS LEDGER
                         , COALESCE(ml.LEDGER_NAME COLLATE DATABASE_DEFAULT, al.be_name, 'Uncoded') AS LEDGER_NAME
                         , l.LEDGER_CD AS LEDGER_CD

                         , COALESCE(ml.PYMNT_JRNL_DT COLLATE DATABASE_DEFAULT, al.PYMNT_JRNL_DT, l.PYMNT_JRNL_DT) AS LEDGER
                         , COALESCE(ml.CASH_PRD COLLATE DATABASE_DEFAULT, al.CASH_PRD, l.CASH_PRD) AS CASH_PRD
                       
                         , COALESCE(ml.REM COLLATE DATABASE_DEFAULT, al.REM, l.REM) AS REM
                         , COALESCE(ml.EXT_REF_NBR COLLATE DATABASE_DEFAULT, al.EXT_REF_NBR, l.EXT_REF_NBR) AS EXT_REF_NBR
                         , COALESCE(ml.TIRS_CASH_TCH_ID COLLATE DATABASE_DEFAULT, al.TIRS_CASH_TCH_ID, l.TIRS_CASH_TCH_ID) AS TIRS_CASH_TCH_ID
                         , COALESCE(ml.AMT COLLATE DATABASE_DEFAULT, al.AMT, l.AMT) AS AMT
                         , COALESCE(ml.CTRD_ID COLLATE DATABASE_DEFAULT, al.CTRD_ID, l.CRTD_ID) AS CTRD_ID
                         , COALESCE(ml.BOOK_DEPT COLLATE DATABASE_DEFAULT, al.BOOK_DEPT, l.BOOK_DEPT) AS BOOK_DEPT
                         , COALESCE(ml.CRTD_DT COLLATE DATABASE_DEFAULT, al.CRTD_DT, l.CRTD_DT) AS CRTD_DT
                         , COALESCE(ml.PYMNT_NBR COLLATE DATABASE_DEFAULT, al.PYMNT_NBR, l.PYMNT_NBR) AS PYMNT_NBR
                         , COALESCE(ml.TIRS_CASH_TCH_DT COLLATE DATABASE_DEFAULT, al.TIRS_CASH_TCH_DT, l.TIRS_CASH_TCH_DT) AS TIRS_CASH_TCH_DT
                         , 4 AS source_key  -- tirs        
                       
			FROM edw_staging.tirs.ledger l

              LEFT JOIN AW_STG.cognos.map_ledger ml
               ON ml.LEDGER_CD COLLATE DATABASE_DEFAULT = l.LEDGER_CD  
               AND ml.ledger_level = 1

              LEFT JOIN EDW_PREPROD.cognos.ATT_LEDGER al
              ON l.LEDGER_CD = al.LEDGER_CD
               AND al.end_date > @run_date
               AND al.start_date <= @run_date

              LEFT JOIN EDW_PREPROD.cognos.att_bill_company bc
              ON l.BILL_COMP_CD = bc.BILL_COMPANY_CD
               AND bc.end_date > @run_date
               AND bc.start_date <= @run_date
             
              LEFT JOIN EDW_PREPROD.cognos.ATT_TIRS_CASH_BRNCH tcb
              ON l.BRNCH_CD = tcb.TIRS_CASH_BRNCH_CD
               AND tcb.end_date > @run_date
               AND tcb.start_date <= @run_date
             
              LEFT JOIN EDW_PREPROD.cognos.ATT_PYMNT_TYP pt
              ON l.pymnt_typ_cd = pt.pymnt_typ_cd
               AND pt.end_date > @run_date
               AND pt.start_date <= @run_date

               WHERE 1 = 1
               --AND ml.BE_ID IS NULL  -- DEBUG
               AND al.BE_ID IS NOT NULL  -- we want our ledger records to be in the ledger dim
               --AND l.LEDGER_CD IN ('1', '10')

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



