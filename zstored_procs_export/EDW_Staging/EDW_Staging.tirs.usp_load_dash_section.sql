-- Database: EDW_Staging
-- Schema: tirs
-- Procedure: usp_load_dash_section


-- edw_staging.tirs.usp_load_dash_section
-- TRUNCATE TABLE EDW_Staging.dbo.dash_TIRS_Section
CREATE PROCEDURE tirs.usp_load_dash_section
/*
-- Author: 			Tom Quinn
-- Date:			Apr 25 2016
-- Description: 	Drops and recreates usp_load_dash_section table.  
-- 25-Apr-2016	TQ	Add Deposit Premium

*/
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

        MERGE dbo.dash_TIRS_Section t
        USING
            ( 
			
			        SELECT  sb.trty_no ,
                sb.und_yr ,
                LTRIM(RTRIM(sb.trty_no)) + LTRIM(RTRIM(sb.und_yr)) AS contract_nbr ,
                SUBSTRING('ABCDEFGHIJKLMNOPQRSTUVWXYZ', section_no, 1) AS section ,
                trty_type_text ,
                lb.desc_txt AS lob ,
                lmt_amt_us ,
                trc_limit_us ,
                SUM(estim_prem_amt) AS estim_prem_amt ,
                SUM(trc_estim_prem_us) AS trc_estim_prem_us ,
                MAX(ISNULL(ced_comm_flat_pct, 0)) AS ced_comm_flat_pct ,
                MAX(ISNULL(brkr_pct, 0)) AS brkr_pct ,
                ISNULL(brkr_base_text, 'Uncoded') AS brkr_base_text ,
                MAX(ISNULL(actual_sign_ln_pct, 0)) AS actual_sign_ln_pct ,
                CASE WHEN tm.rpt_ofc_cd IN ( '04', '05' ) THEN 'USA'
                     ELSE 'INTERNATIONAL'
                END AS Region ,
                ro.rpt_ofc_nm AS ReportingOffice ,
                tm.effective_dt AS effective_date ,
                SUM(ISNULL(depPrem.DepositPremiumAmountUSDOurShare, 0)) DepositPremiumAmountUSDOurShare
        --INTO    dbo.dash_TIRS_Section
        FROM    SRC_TIRS_DB.dbo.EDW_UW_03SubjBus sb ( NOLOCK )
                INNER JOIN SRC_TIRS_DB.rt.xrf_lob_cds lb ( NOLOCK ) ON lb.lob_cd = sb.lob_cd
                INNER JOIN SRC_TIRS_DB.rt.trty_master tm ( NOLOCK ) ON tm.trty_key = sb.trty_key
                INNER JOIN SRC_TIRS_DB.rt.xrf_rpt_ofc ro ( NOLOCK ) ON tm.rpt_ofc_cd = ro.rpt_ofc_cd
                LEFT OUTER JOIN ( SELECT    trty_no ,
                                            und_yr ,
                                            section_number ,
                                            SUM(deposit_prem_amt_usd) deposit_prem_amt_usd ,
                                            SUM(DepositPremiumAmountUSDOurShare) DepositPremiumAmountUSDOurShare
                                  FROM      ( SELECT    tm.trty_no ,
                                                        tm.und_yr ,
                                                        tm.trty_key ,
                                                        ts.section_key ,
                                                        SUBSTRING('ABCDEFGHIJKLMNOPQRSTUVWXYZ',
                                                              section_no, 1) section_number ,
                                                        tp.curr_cd ,
                                                        xxx.xch_rt ,
                                                        xxx.curr_nm ,
                                                        xxx.curr_iso_cd ,
                                                        co_ins_factor_prem ,
                                                        actual_sign_pct ,
                                                        SUM(deposit_prem_amt) deposit_prem_amt ,
                                                        SUM(deposit_prem_amt)
                                                        * xxx.xch_rt deposit_prem_amt_usd ,
                                                        CASE WHEN co_ins_factor_prem = 'Y'
                                                             THEN ( ( 100
                                                              - co_ins_factor_pct )
                                                              / 100 )
                                                             ELSE 1
                                                        END
                                                        * CASE
                                                              WHEN tm.trty_or_fac_flg = 'F'
                                                              THEN 1
                                                              ELSE ( tm.actual_sign_pct
                                                              / 100 )
                                                          END
                                                        * ISNULL(( SUM(deposit_prem_amt)
                                                              * xxx.xch_rt ),
                                                              0) AS DepositPremiumAmountUSDOurShare
                                              FROM      SRC_TIRS_DB.dbo.trty_premium tp
                                                        INNER JOIN SRC_TIRS_DB.rt.trty_section ts ON ts.section_key = tp.section_key
                                                              AND tp.trty_key = ts.trty_key
                                                        INNER JOIN SRC_TIRS_DB.rt.trty_master tm ON tm.trty_key = tp.trty_key
                                                        INNER JOIN SRC_TIRS_DB.dbo.xrf_curr_cds xxx ON xxx.curr_cd = tp.curr_cd
                                                              AND xxx.latest_rates_flg = 'Y'
                                              WHERE     ISNULL(tp.deposit_prem_amt,
                                                              0) <> 0
                                              GROUP BY  tm.trty_no ,
                                                        tm.und_yr ,
                                                        tm.trty_key ,
                                                        ts.section_key ,
                                                        SUBSTRING('ABCDEFGHIJKLMNOPQRSTUVWXYZ',
                                                              section_no, 1) ,
                                                        tp.curr_cd ,
                                                        xxx.xch_rt ,
                                                        xxx.curr_nm ,
                                                        xxx.curr_iso_cd ,
                                                        co_ins_factor_prem ,
                                                        co_ins_factor_pct ,
                                                        tm.trty_or_fac_flg ,
                                                        tm.actual_sign_pct
                                            ) t1
                                  GROUP BY  trty_no ,
                                            und_yr ,
                                            t1.section_number
                                ) depPrem ON depPrem.trty_no = sb.trty_no
                                             AND depPrem.und_yr = sb.und_yr
                                             AND depPrem.section_number = SUBSTRING('ABCDEFGHIJKLMNOPQRSTUVWXYZ',
                                                              section_no, 1)
        WHERE   1 = 1
                AND sb.trty_key IN (
                SELECT  tq.max_trty_key
                FROM    ( SELECT    trty_no ,
                                    und_yr ,
                                    MAX(trty_key) max_trty_key
                          FROM      SRC_TIRS_DB.dbo.trty_master
                          GROUP BY  trty_no ,
                                    und_yr
                        ) tq )
                --AND sb.trty_no IN ( 15317 )
        GROUP BY sb.trty_no ,
                sb.und_yr ,
                LTRIM(RTRIM(sb.trty_no)) + LTRIM(RTRIM(sb.und_yr)) ,
                SUBSTRING('ABCDEFGHIJKLMNOPQRSTUVWXYZ', section_no, 1) ,
                trty_type_text ,
                lb.desc_txt ,
                lmt_amt_us ,
                trc_limit_us ,
                trc_estim_prem_us ,
                brkr_base_text ,
                CASE WHEN tm.rpt_ofc_cd IN ( '04', '05' ) THEN 'USA'
                     ELSE 'INTERNATIONAL'
                END ,
                ro.rpt_ofc_nm ,
                tm.effective_dt

            ) AS s
        ON ( t.contract_nbr = s.contract_nbr
             AND t.section = s.section
             AND t.lob = s.lob
             AND t.effective_date = s.effective_date
           )
        WHEN NOT MATCHED BY TARGET THEN
            INSERT ( trty_no ,
                     und_yr ,
                     contract_nbr ,
                     section ,
                     trty_type_text ,
                     lob ,
                     lmt_amt_us ,
                     trc_limit_us ,
                     estim_prem_amt ,
                     trc_estim_prem_us ,
                     ced_comm_flat_pct ,
                     brkr_pct ,
                     brkr_base_text ,
                     actual_sign_ln_pct ,
                     Region ,
                     ReportingOffice ,
                     effective_date ,
                     DepositPremiumAmountUSDOurShare
                   )
            VALUES ( s.trty_no ,
                     s.und_yr ,
                     s.contract_nbr ,
                     s.section ,
                     s.trty_type_text ,
                     s.lob ,
                     s.lmt_amt_us ,
                     s.trc_limit_us ,
                     s.estim_prem_amt ,
                     s.trc_estim_prem_us ,
                     s.ced_comm_flat_pct ,
                     s.brkr_pct ,
                     s.brkr_base_text ,
                     s.actual_sign_ln_pct ,
                     s.Region ,
                     s.ReportingOffice ,
                     s.effective_date ,
                     s.DepositPremiumAmountUSDOurShare
                   )
        WHEN MATCHED THEN
            UPDATE SET
                    trty_no = s.trty_no ,
                    und_yr = s.und_yr ,
                    contract_nbr = s.contract_nbr ,
                    section = s.section ,
                    trty_type_text = s.trty_type_text ,
                    lob = s.lob ,
                    lmt_amt_us = s.lmt_amt_us ,
                    trc_limit_us = s.trc_limit_us ,
                    estim_prem_amt = s.estim_prem_amt ,
                    trc_estim_prem_us = s.trc_estim_prem_us ,
                    ced_comm_flat_pct = s.ced_comm_flat_pct ,
                    brkr_pct = s.brkr_pct ,
                    brkr_base_text = s.brkr_base_text ,
                    actual_sign_ln_pct = s.actual_sign_ln_pct ,
                    Region = s.Region ,
                    ReportingOffice = s.ReportingOffice ,
                    DepositPremiumAmountUSDOurShare = s.DepositPremiumAmountUSDOurShare
        WHEN NOT MATCHED BY SOURCE THEN
            DELETE;
						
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


