-- Database: AW_SRC
-- Schema: tirs
-- Procedure: load_trty_master


CREATE PROC tirs.load_trty_master

/*
-- Author: 			N Reilly
-- Date:			Mar 15 2011 
-- Description: 	Loads AW_SRC.tirs.trty_master
-- 2014-10-15	tq	Added actuarial	
-- 2014-10-16	tq	Added actuarial	id to hash
-- 12/10/2014	Robert Mc Gonigle  Added priority_cd and group_key fields.
--                               AccuRev 1094. INC0180999, CCB #4500.
-- 06/26/2015	Robert Mc Gonigle  Added loss_ratio field.
--                               AccuRev 1523. INC0215418, CCB #5262.*/
-- 08/10/2015	Robert Mc Gonigle  Added assumed_ceded_flg, pro_xol_flg and new_renew_flg fields.
--                               AccuRev 1605. INC0224449, CCB #5420.*/
-- 03/05/2016	Robert Mc Gonigle  Added actual_sign_pct field.
--                               AccuRev 2217. INC0281635, CCB #6775.*/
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
    SET @v_process_name = 'load_trty_master'
    SET @v_source_name = 'AW_STG.tirs.trty_master'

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

        MERGE AW_SRC.tirs.trty_master dest
            USING 
                ( SELECT    trty_key ,
                            trty_no ,
                            und_yr ,
                            trty_nm ,
                            status_flg ,
                            effective_dt ,
                            rpt_ofc_cd ,
                            trty_or_fac_flg ,
                            sub_dept_key ,
                            und_id_current ,
                            bill_co_br_key ,
                            bill_contact ,
                            bill_co_ref ,
                            brkr_br_key ,
                            brkr_contact_nm ,
                            brkr_ref_no ,
                            canc_days ,
                            canc_freq_cd ,
                            canc_by_cd ,
                            canc_cd ,
                            ceding_co_contact ,
                            ceding_co_ref ,
                            ceding_co_br_key ,
                            tpa_br_key ,
                            mga_br_key ,
                            pnoc_by_cd ,
                            sched_f_co_br_key ,
                            stop_pymt_flg ,
                            stop_pymt_cd ,
                            continuous_flg ,
                            active_dt ,
                            canc_dt ,
                            expiration_dt ,
                            inception_dt ,
                            last_uw_audit_dt ,
                            multi_yr_from_dt ,
                            multi_yr_to_dt ,
                            reactivate_dt ,
                            stop_pymt_dt ,
                            terms_of_trd_dt ,
							              actrl_id,
							              priority_cd,
							              group_key,
							              loss_ratio,
							              assumed_ceded_flg,
							              pro_xol_flg,
							              new_renew_flg,
							              actual_sign_pct,
                            SUBSTRING(master.dbo.fn_varbintohexstr(HASHBYTES('SHA1',
                                                              ( CAST(trty_no AS VARCHAR(20))
                                                              + ISNULL(und_yr,
                                                              'NULL')
                                                              + ISNULL(trty_nm,
                                                              'NULL')
                                                              + ISNULL(status_flg,
                                                              'NULL')
                                                              + CAST(effective_dt AS VARCHAR(20))
                                                              + ISNULL(rpt_ofc_cd,
                                                              'NULL')
                                                              + ISNULL(trty_or_fac_flg,
                                                              'NULL')
                                                              + ISNULL(CAST(sub_dept_key AS VARCHAR(20)),
                                                              'NULL')
                                                              + ISNULL(CAST(und_id_current AS VARCHAR(20)),
                                                              'NULL')
                                                              + ISNULL(CAST(bill_co_br_key AS VARCHAR(20)),
                                                              'NULL')
                                                              + ISNULL(bill_contact,
                                                              'NULL')
                                                              + ISNULL(bill_co_ref,
                                                              'NULL')
                                                              + CAST(brkr_br_key AS VARCHAR(20))
                                                              + ISNULL(brkr_contact_nm,
                                                              'NULL')
                                                              + ISNULL(brkr_ref_no,
                                                              'NULL')
                                                              + ISNULL(CAST(canc_days AS VARCHAR(20)),
                                                              'NULL')
                                                              + ISNULL(canc_freq_cd,
                                                              'NULL')
                                                              + ISNULL(CAST(canc_by_cd AS VARCHAR(20)),
                                                              'NULL')
                                                              + ISNULL(CAST(canc_cd AS VARCHAR(20)),
                                                              'NULL')
                                                              + ISNULL(ceding_co_contact,
                                                              'NULL')
                                                              + ISNULL(ceding_co_ref,
                                                              'NULL')
                                                              + ISNULL(CAST(ceding_co_br_key AS VARCHAR(20)),
                                                              'NULL')
                                                              + ISNULL(CAST(tpa_br_key AS VARCHAR(20)),
                                                              'NULL')
                                                              + ISNULL(CAST(mga_br_key AS VARCHAR(20)),
                                                              'NULL')
                                                              + ISNULL(CAST(pnoc_by_cd AS VARCHAR(20)),
                                                              'NULL')
                                                              + ISNULL(CAST(sched_f_co_br_key AS VARCHAR(20)),
                                                              'NULL')
                                                              + ISNULL(stop_pymt_flg,
                                                              'NULL')
                                                              + ISNULL(CAST(stop_pymt_cd AS VARCHAR(20)),
                                                              'NULL')
                                                              + ISNULL(continuous_flg,
                                                              'NULL')
                                                              + ISNULL(CAST(active_dt AS VARCHAR(20)),
                                                              'NULL')
                                                              + ISNULL(CAST(canc_dt AS VARCHAR(20)),
                                                              'NULL')
                                                              + ISNULL(CAST(expiration_dt AS VARCHAR(20)),
                                                              'NULL')
                                                              + ISNULL(CAST(inception_dt AS VARCHAR(20)),
                                                              'NULL')
                                                              + ISNULL(CAST(last_uw_audit_dt AS VARCHAR(20)),
                                                              'NULL')
                                                              + ISNULL(CAST(multi_yr_from_dt AS VARCHAR(20)),
                                                              'NULL')
                                                              + ISNULL(CAST(multi_yr_to_dt AS VARCHAR(20)),
                                                              'NULL')
                                                              + ISNULL(CAST(reactivate_dt AS VARCHAR(20)),
                                                              'NULL')
                                                              + ISNULL(CAST(stop_pymt_dt AS VARCHAR(20)),
                                                              'NULL')
															                                -- actrl_id
															                                + ISNULL(CAST(actrl_id AS VARCHAR(20)),
                                                                                            'NULL')
															                                -- priority_cd
															                                + ISNULL(CAST(priority_cd AS VARCHAR(20)),
                                                                                            'NULL')
															                                -- group_key
															                                + ISNULL(CAST(group_key AS VARCHAR(20)),
                                                                                            'NULL')
															                                -- loss_ratio
															                                + ISNULL(CAST(loss_ratio AS VARCHAR(20)),
                                                                                            'NULL')
															                                -- assumed_ceded_flg
															                                + ISNULL(CAST(assumed_ceded_flg AS VARCHAR(20)),
                                                                                            'NULL')
															                                -- pro_xol_flg
															                                + ISNULL(CAST(pro_xol_flg AS VARCHAR(20)),
                                                                                            'NULL')
															                                -- new_renew_flg
															                                + ISNULL(CAST(new_renew_flg AS VARCHAR(20)),
                                                                                            'NULL')
															                                -- actual_sign_pct
															                                + ISNULL(CAST(actual_sign_pct AS VARCHAR(20)),
                                                                                            'NULL')                                                                                            
                                                              + ISNULL(CAST(terms_of_trd_dt AS VARCHAR(20)),
                                                              'NULL') ))), 3,
                                      32) AS hash_value
                  FROM      aw_stg.tirs.trty_master
                ) AS src
            ON dest.trty_key = src.trty_key
            WHEN NOT MATCHED 
                THEN INSERT (
                              trty_key ,
                              trty_no ,
                              und_yr ,
                              trty_nm ,
                              status_flg ,
                              effective_dt ,
                              rpt_ofc_cd ,
                              trty_or_fac_flg ,
                              sub_dept_key ,
                              und_id_current ,
                              bill_co_br_key ,
                              bill_contact ,
                              bill_co_ref ,
                              brkr_br_key ,
                              brkr_contact_nm ,
                              brkr_ref_no ,
                              canc_days ,
                              canc_freq_cd ,
                              canc_by_cd ,
                              canc_cd ,
                              ceding_co_contact ,
                              ceding_co_ref ,
                              ceding_co_br_key ,
                              tpa_br_key ,
                              mga_br_key ,
                              pnoc_by_cd ,
                              sched_f_co_br_key ,
                              stop_pymt_flg ,
                              stop_pymt_cd ,
                              continuous_flg ,
                              active_dt ,
                              canc_dt ,
                              expiration_dt ,
                              inception_dt ,
                              last_uw_audit_dt ,
                              multi_yr_from_dt ,
                              multi_yr_to_dt ,
                              reactivate_dt ,
                              stop_pymt_dt ,
                              terms_of_trd_dt ,
							                actrl_id ,
							                priority_cd ,
							                group_key ,
							                loss_ratio ,
							                assumed_ceded_flg,
							                pro_xol_flg,
							                new_renew_flg,
							                actual_sign_pct,
                              hash_value
		                    )
                    VALUES  ( src.trty_key ,
                              src.trty_no ,
                              src.und_yr ,
                              src.trty_nm ,
                              src.status_flg ,
                              src.effective_dt ,
                              src.rpt_ofc_cd ,
                              src.trty_or_fac_flg ,
                              src.sub_dept_key ,
                              src.und_id_current ,
                              src.bill_co_br_key ,
                              src.bill_contact ,
                              src.bill_co_ref ,
                              src.brkr_br_key ,
                              src.brkr_contact_nm ,
                              src.brkr_ref_no ,
                              src.canc_days ,
                              src.canc_freq_cd ,
                              src.canc_by_cd ,
                              src.canc_cd ,
                              src.ceding_co_contact ,
                              src.ceding_co_ref ,
                              src.ceding_co_br_key ,
                              src.tpa_br_key ,
                              src.mga_br_key ,
                              src.pnoc_by_cd ,
                              src.sched_f_co_br_key ,
                              src.stop_pymt_flg ,
                              src.stop_pymt_cd ,
                              src.continuous_flg ,
                              src.active_dt ,
                              src.canc_dt ,
                              src.expiration_dt ,
                              src.inception_dt ,
                              src.last_uw_audit_dt ,
                              src.multi_yr_from_dt ,
                              src.multi_yr_to_dt ,
                              src.reactivate_dt ,
                              src.stop_pymt_dt ,
                              src.terms_of_trd_dt ,
						                  src.actrl_id,
							  						  src.priority_cd,
							                src.group_key,
							                src.loss_ratio,
							                src.assumed_ceded_flg,
							                src.pro_xol_flg,
							                src.new_renew_flg,
							                src.actual_sign_pct,
                              src.hash_value
                            )
            WHEN MATCHED AND dest.hash_value != src.hash_value
                THEN UPDATE
                    SET     trty_no = src.trty_no ,
                            und_yr = src.und_yr ,
                            trty_nm = src.trty_nm ,
                            status_flg = src.status_flg ,
                            effective_dt = src.effective_dt ,
                            rpt_ofc_cd = src.rpt_ofc_cd ,
                            trty_or_fac_flg = src.trty_or_fac_flg ,
                            sub_dept_key = src.sub_dept_key ,
                            und_id_current = src.und_id_current ,
                            bill_co_br_key = src.bill_co_br_key ,
                            bill_contact = src.bill_contact ,
                            bill_co_ref = src.bill_co_ref ,
                            brkr_br_key = src.brkr_br_key ,
                            brkr_contact_nm = src.brkr_contact_nm ,
                            brkr_ref_no = src.brkr_ref_no ,
                            canc_days = src.canc_days ,
                            canc_freq_cd = src.canc_freq_cd ,
                            canc_by_cd = src.canc_by_cd ,
                            canc_cd = src.canc_cd ,
                            ceding_co_contact = src.ceding_co_contact ,
                            ceding_co_ref = src.ceding_co_ref ,
                            ceding_co_br_key = src.ceding_co_br_key ,
                            tpa_br_key = src.tpa_br_key ,
                            mga_br_key = src.mga_br_key ,
                            pnoc_by_cd = src.pnoc_by_cd ,
                            sched_f_co_br_key = src.sched_f_co_br_key ,
                            stop_pymt_flg = src.stop_pymt_flg ,
                            stop_pymt_cd = src.stop_pymt_cd ,
                            continuous_flg = src.continuous_flg ,
                            active_dt = src.active_dt ,
                            canc_dt = src.canc_dt ,
                            expiration_dt = src.expiration_dt ,
                            inception_dt = src.inception_dt ,
                            last_uw_audit_dt = src.last_uw_audit_dt ,
                            multi_yr_from_dt = src.multi_yr_from_dt ,
                            multi_yr_to_dt = src.multi_yr_to_dt ,
                            reactivate_dt = src.reactivate_dt ,
                            stop_pymt_dt = src.stop_pymt_dt ,
                            terms_of_trd_dt = src.terms_of_trd_dt ,
                            actrl_id = src.actrl_id ,
                            priority_cd = src.priority_cd ,
                            group_key = src.group_key ,
                            loss_ratio = src.loss_ratio ,
            							  assumed_ceded_flg = src.assumed_ceded_flg,
							              pro_xol_flg = src.pro_xol_flg,
							              new_renew_flg = src.new_renew_flg,
							              actual_sign_pct = src.actual_sign_pct,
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
        EXEC etl.dbo.insert_error_log @v_process_name = @v_process_name,
            @user_message = @v_user_message, @status = 0,
            @remedy = 'Contact DB-DW'

/*Raise error to SQL Agent*/
        SET @v_user_message = @v_user_message + ERROR_MESSAGE();
        RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

    END CATCH

