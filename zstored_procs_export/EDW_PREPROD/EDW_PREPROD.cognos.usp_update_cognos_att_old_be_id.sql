-- Database: EDW_PREPROD
-- Schema: cognos
-- Procedure: usp_update_cognos_att_old_be_id


CREATE PROCEDURE cognos.usp_update_cognos_att_old_be_id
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

		------------------------------------------------------------------------------------------------
		--- START ATT_PLCY
		------------------------------------------------------------------------------------------------

		--for Dragon and OpenBox we are using the PLCY_CD as the BE_ID
        UPDATE  c
        SET     c.old_be_id = c.mstr_plcy_cd
        FROM    cognos.att_plcy AS c
        WHERE   c.source_key IN (1,3) and c.old_be_id is null;

		--For new records with no old ATT_PLCY entries, we set old_be_id to 'P' + be_id.
		--We don't want to do this for OB or Dragon though - they use PLCY_CD as BE_ID. This was handled above.
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_plcy AS c
        WHERE   c.source_key NOT IN (1,3) and c.be_id > 1 and c.old_be_id is null;

		------------------------------------------------------------------------------------------------
		--- END ATT_PLCY
		------------------------------------------------------------------------------------------------

		------------------------------------------------------------------------------------------------
		--- START ATT_PLCY_SECT
		------------------------------------------------------------------------------------------------

		--for Dragon and OpenBox we are using the PLCY_SECT_CD as the BE_ID
        UPDATE  c
        SET     c.old_be_id = c.plcy_sect_cd
        FROM    cognos.att_plcy_sect AS c
        WHERE   c.source_key IN (1, 3) and c.old_be_id is null;

		--For new records with no old ATT_PLCY_SECT entries, we set old_be_id to 'P' + be_id.
		--We don't want to do this for OB or Dragon though - they use PLCY_SECT_CD as BE_ID. This was handled above.
		UPDATE  c
		SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
		FROM    cognos.att_plcy_sect AS c 
		WHERE   c.source_key NOT IN (1, 3) and c.be_id > 1 and c.old_be_id is null;

		------------------------------------------------------------------------------------------------
		--- END ATT_PLCY_SECT
		------------------------------------------------------------------------------------------------

		------------------------------------------------------------------------------------------------
		--- START ATT_PLCY_SECT_DET
		------------------------------------------------------------------------------------------------

		--for Dragon and OpenBox we are using the PLCY_SECT_DET_CD as the BE_ID
        UPDATE  c
        SET     c.old_be_id = c.plcy_sect_det_cd
        FROM    cognos.att_plcy_sect_det AS c
        WHERE   c.source_key IN (1, 3) and c.old_be_id is null;

		--For new records with no old ATT_PLCY_SECT_DET entries, we set old_be_id to 'P' + be_id.
		--We don't want to do this for OB or Dragon though - they use PLCY_SECT_DET_CD as BE_ID. This was handled above.
		UPDATE  c
		SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
		FROM    EDW_PREPROD.cognos.att_plcy_sect_det AS c
		WHERE   c.source_key NOT IN (1, 3) AND c.be_id > 1 and c.old_be_id is null;

		------------------------------------------------------------------------------------------------
		--- END ATT_PLCY_SECT_DET
		------------------------------------------------------------------------------------------------

		------------------------------------------------------------------------------------------------
		--- START ATT_COV
		------------------------------------------------------------------------------------------------

		--for Dragon and OpenBox we are using the COV_CD as the BE_ID
        UPDATE  c
        SET     c.old_be_id = c.cov_cd
        FROM    cognos.att_cov AS c
        WHERE   c.source_key IN (1, 3) and c.old_be_id is null;

		--For new records with no old ATT_COV entries, we set old_be_id to 'P' + be_id.
		--We don't want to do this for OB or Dragon though - they use COV_CD as BE_ID. This was handled above.
		UPDATE  c
		SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10)) -- select count(0)
		FROM    cognos.att_cov AS c
		WHERE   c.source_key NOT IN (1, 3) and c.be_id > 1 and c.old_be_id is null;

		------------------------------------------------------------------------------------------------
		--- END ATT_COV
		------------------------------------------------------------------------------------------------

		------------------------------------------------------------------------------------------------
		--- START ATT_CLM
		------------------------------------------------------------------------------------------------

		--for Dragon and OpenBox we are using the CLM_CD as the be_id
		UPDATE  c
        SET     c.old_be_id = c.clm_cd
        FROM    cognos.att_CLM AS c
		WHERE   c.source_key IN (1, 3) and c.old_be_id is null;

		--For new records with no old ATT_CLM entries, we set old_be_id to 'P' + be_id.
		--We don't want to do this for OB or Dragon though - they use CLM_CD as BE_ID. This was handled above.
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_CLM AS c
        WHERE   c.source_key NOT IN (1, 3) AND c.be_id > 1 and c.old_be_id is null;

		------------------------------------------------------------------------------------------------
		--- END ATT_CLM
		------------------------------------------------------------------------------------------------

		------------------------------------------------------------------------------------------------
		--- START ATT_CLM_SECT
		------------------------------------------------------------------------------------------------

		--for Dragon and OpenBox we are using the CLM_SECT_CD as the be_id
        UPDATE  c
        SET     c.old_be_id = c.clm_sect_cd
        FROM    cognos.att_CLM_SECT AS c
		WHERE   c.be_name = 'Darwin Claim Section' and c.old_be_id is null;

        -- OpenBox
        UPDATE  c
        SET     c.old_be_id = c.clm_sect_cd
        FROM    cognos.att_CLM_SECT AS c
		WHERE   c.source_key = 1 and c.old_be_id is null;

		--For new records with no old ATT_CLM_SECT entries, we set old_be_id to 'P' + be_id.
		--We don't want to do this for OB or Dragon though - they use CLM_SECT_CD as BE_ID. This was handled above.
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_CLM_SECT AS c
        WHERE   c.be_name <> 'Darwin Claim Section' AND c.source_key <> 1 AND c.be_id > 1 and c.old_be_id is null;

		------------------------------------------------------------------------------------------------
		--- END ATT_CLM_SECT
		------------------------------------------------------------------------------------------------

		------------------------------------------------------------------------------------------------
		--- START REFERENCE DIMENSIONS
		------------------------------------------------------------------------------------------------

	    UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_assrd AS c
                INNER JOIN dbo.ATT_ASSRD AS d ON c.assrd_cd = d.ASSRD_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                 AND d.end_date = '12/31/9999' and c.end_date = '12/31/9999'
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');

        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_assrd AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_ASSRD AS d
                             WHERE  c.assrd_cd = d.ASSRD_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                 AND d.end_date = '12/31/9999' and c.end_date = '12/31/9999'
									 )
                AND c.be_id > 1 and c.old_be_id is null;

        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_transaction_assured AS c
                INNER JOIN dbo.ATT_TRANSACTION_ASSURED AS d ON c.transaction_assured_code = d.TRANSACTION_ASSURED_CODE COLLATE SQL_Latin1_General_CP1_CI_AS
                                                              --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_transaction_assured AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_TRANSACTION_ASSURED AS d
                             WHERE  c.transaction_assured_code = d.TRANSACTION_ASSURED_CODE COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1 and c.old_be_id is null;

        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_ca AS c
                INNER JOIN dbo.ATT_CA AS d ON c.ca_cd = d.CA_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                              --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_ca AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_CA AS d
                             WHERE  c.ca_cd = d.CA_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1 and c.old_be_id is null;

        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_CLAIMANT AS c
                INNER JOIN dbo.ATT_CLAIMANT AS d ON c.CLMT_CODE = d.CLMT_CODE COLLATE SQL_Latin1_General_CP1_CI_AS
                                                    --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_CLAIMANT AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_CLAIMANT AS d
                             WHERE  c.CLMT_CODE = d.CLMT_CODE COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1 and c.old_be_id is null;

        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_payee AS c
                INNER JOIN dbo.ATT_PAYEE AS d ON c.payee_cd = d.PAYEE_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                 --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_payee AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_PAYEE AS d
                             WHERE  c.payee_cd = d.PAYEE_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1 and c.old_be_id is null;

        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_brkr AS c
                INNER JOIN dbo.ATT_BRKR AS d ON c.brkr_cd = d.BRKR_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_brkr AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_BRKR AS d
                             WHERE  c.brkr_cd = d.BRKR_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1 and c.old_be_id is null;

        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_transaction_broker AS c
                INNER JOIN dbo.ATT_TRANSACTION_BROKER AS d ON c.transaction_broker_code = d.TRANSACTION_BROKER_CODE COLLATE SQL_Latin1_General_CP1_CI_AS
                                                              --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_transaction_broker AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_TRANSACTION_BROKER AS d
                             WHERE  c.transaction_broker_code = d.TRANSACTION_BROKER_CODE COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1 and c.old_be_id is null;

        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_brkr_cont AS c
                INNER JOIN dbo.ATT_BRKR_CONT AS d ON c.brkr_cont_cd = d.BRKR_CONT_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                     --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_brkr_cont AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_BRKR_CONT AS d
                             WHERE  c.brkr_cont_cd = d.BRKR_CONT_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1 and c.old_be_id is null;

--Step 1: Update OLD_BE_ID for all cognos.att_* with the BE_ID of dbo.att_* tables for respective codes
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_actn AS c
                INNER JOIN dbo.ATT_ACTN AS d ON c.actn_cd = d.ACTN_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_plcy_intrnl_stat AS c
                INNER JOIN dbo.ATT_PLCY_INTRNL_STAT AS d ON c.plcy_intrnl_stat_cd = d.PLCY_INTRNL_STAT_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                            --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_clm_stat AS c
                INNER JOIN dbo.ATT_CLM_STAT AS d ON c.clm_status_cd = d.CLM_STATUS_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                    --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_sect AS c
                INNER JOIN dbo.ATT_SECT AS d ON c.sect_cd = d.SECT_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_loss_anal3 AS c
                INNER JOIN dbo.ATT_LOSS_ANAL3 AS d ON c.loss_anal3_cd = d.LOSS_ANAL3_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                      --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_alloc_bal_level AS c
                INNER JOIN dbo.ATT_ALLOC_BAL_LEVEL AS d ON c.alloc_bal_level_cd = d.ALLOC_BAL_LEVEL_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                           --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_plcy_lob AS c
                INNER JOIN dbo.ATT_PLCY_LOB AS d ON c.plcy_lob_cd = d.PLCY_LOB_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                    --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_clm_typ AS c
                INNER JOIN dbo.ATT_CLM_TYP AS d ON c.clm_type_cd = d.CLM_TYPE_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                   --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_sett_comp AS c
                INNER JOIN dbo.ATT_SETT_COMP AS d ON c.sett_comp_cd = d.SETT_COMP_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                     --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_loss_anal4 AS c
                INNER JOIN dbo.ATT_LOSS_ANAL4 AS d ON c.loss_anal4_cd = d.LOSS_ANAL4_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                      --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_alloc_mthd AS c
                INNER JOIN dbo.ATT_ALLOC_MTHD AS d ON c.alloc_mthd_cd = d.ALLOC_MTHD_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                      --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_plcy_puc AS c
                INNER JOIN dbo.ATT_PLCY_PUC AS d ON c.plcy_puc_cd = d.PLCY_PUC_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                    --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_clm_usr AS c
                INNER JOIN dbo.ATT_CLM_USR AS d ON c.clm_usr_cd = d.CLM_USR_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                   --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_skeleton_risk_flg AS c
                INNER JOIN dbo.ATT_SKELETON_RISK_FLG AS d ON c.skeleton_risk_flg_cd = d.SKELETON_RISK_FLG_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                             --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_loss_area AS c
                INNER JOIN dbo.ATT_LOSS_AREA AS d ON c.loss_area_cd = d.LOSS_AREA_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                     --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_alloc_sess_sts AS c
                INNER JOIN dbo.ATT_ALLOC_SESS_STS AS d ON c.alloc_sess_sts_cd = d.ALLOC_SESS_STS_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                          --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_plcy_rec_type AS c
                INNER JOIN dbo.ATT_PLCY_REC_TYPE AS d ON c.plcy_rec_type_cd = d.PLCY_REC_TYPE_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                         --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_const AS c
                INNER JOIN dbo.ATT_CONST AS d ON c.const_cd = d.CONST_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                 --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_subj AS c
                INNER JOIN dbo.ATT_SUBJ AS d ON c.subj_cd = d.SUBJ_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_lvl1_cat AS c
                INNER JOIN dbo.ATT_LVL1_CAT AS d ON c.lvl1_cat_cd = d.LVL1_CAT_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                    --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_alloc_src AS c
                INNER JOIN dbo.ATT_ALLOC_SRC AS d ON c.alloc_src_cd = d.ALLOC_SRC_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                     --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_thrd_mvmt_lst_mvd AS c
                INNER JOIN dbo.ATT_THRD_MVMT_LST_MVD AS d ON c.thrd_mvmt_lst_mvd_cd = d.THRD_MVMT_LST_MVD_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                             --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_lvl2_cat AS c
                INNER JOIN dbo.ATT_LVL2_CAT AS d ON c.lvl2_cat_cd = d.LVL2_CAT_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                    --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_loss_anal2 AS c
                INNER JOIN dbo.ATT_LOSS_ANAL2 AS d ON c.loss_anal2_cd = d.LOSS_ANAL2_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                      --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_alloc_status AS c
                INNER JOIN dbo.ATT_ALLOC_STATUS AS d ON c.alloc_cd = d.ALLOC_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                        --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_ctry_of_orig AS c
                INNER JOIN dbo.ATT_CTRY_OF_ORIG AS d ON c.ctry_of_orig_cd = d.CTRY_OF_ORIG_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                        --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_transaction_aslob AS c
                INNER JOIN dbo.ATT_TRANSACTION_ASLOB AS d ON c.transaction_aslob_code = d.TRANSACTION_ASLOB_CODE COLLATE SQL_Latin1_General_CP1_CI_AS
                                                             --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_lvl3_cat AS c
                INNER JOIN dbo.ATT_LVL3_CAT AS d ON c.lvl3_cat_cd = d.LVL3_CAT_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                    --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_AMOUNT_RETAINED_FLAG AS c
                INNER JOIN dbo.ATT_AMOUNT_RETAINED_FLAG AS d ON c.AMOUNT_RETAINED_FLAG_CODE = d.AMOUNT_RETAINED_FLAG_CODE COLLATE SQL_Latin1_General_CP1_CI_AS
                                                              --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_plcy_stat AS c
                INNER JOIN dbo.ATT_PLCY_STAT AS d ON c.plcy_stat_cd = d.PLCY_STAT_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                     --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_dnl_rsn AS c
                INNER JOIN dbo.ATT_DNL_RSN AS d ON c.dnl_rsn_cd = d.DNL_RSN_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                   --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_masterclass1 AS c
                INNER JOIN dbo.ATT_MASTERCLASS1 AS d ON c.masterclass1_cd = d.MASTERCLASS1_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                        --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_aslob AS c
                INNER JOIN dbo.ATT_ASLOB AS d ON c.aslob_code = d.ASLOB_CODE COLLATE SQL_Latin1_General_CP1_CI_AS
                                                 --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_plcy_term AS c
                INNER JOIN dbo.ATT_PLCY_TERM AS d ON c.plcy_term_cd = d.PLCY_TERM_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                     --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_dt_loss_qual AS c
                INNER JOIN dbo.ATT_DT_LOSS_QUAL AS d ON c.dt_loss_qual_cd = d.DT_LOSS_QUAL_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                        --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_mjr_ac_type AS c
                INNER JOIN dbo.ATT_MJR_AC_TYPE AS d ON c.mjr_ac_type_cd = d.MJR_AC_TYPE_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                       --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_assmd_direct AS c
                INNER JOIN dbo.ATT_ASSMD_DIRECT AS d ON c.assmd_direct_cd = d.ASSMD_DIRECT_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                        --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_plcy_type AS c
                INNER JOIN dbo.ATT_PLCY_TYPE AS d ON c.plcy_type_cd = d.PLCY_TYPE_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                     --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_ech AS c
                INNER JOIN dbo.ATT_ECH AS d ON c.ech_cd = d.ECH_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                               --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_transaction_insurer AS c
                INNER JOIN dbo.ATT_TRANSACTION_INSURER AS d ON c.transaction_insurer_code = d.TRANSACTION_INSURER_CODE COLLATE SQL_Latin1_General_CP1_CI_AS
                                                              --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_mnr_ac_type AS c
                INNER JOIN dbo.ATT_MNR_AC_TYPE AS d ON c.mnr_ac_type_cd = d.MNR_AC_TYPE_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                       --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
      
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_preallocation_group AS c
                INNER JOIN dbo.ATT_PREALLOCATION_GROUP AS d ON c.preallocation_group_code = d.PREALLOCATION_GROUP_CODE COLLATE SQL_Latin1_General_CP1_CI_AS
                                                              --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_ent_usr AS c
                INNER JOIN dbo.ATT_ENT_USR AS d ON c.ent_usr_cd = d.ENT_USR_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                   --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_transaction_lob AS c
                INNER JOIN dbo.ATT_TRANSACTION_LOB AS d ON c.transaction_line_of_busin = d.TRANSACTION_LINE_OF_BUSIN COLLATE SQL_Latin1_General_CP1_CI_AS
                                                           --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_narrative AS c
                INNER JOIN dbo.ATT_NARRATIVE AS d ON c.narrative_code = d.NARRATIVE_CODE COLLATE SQL_Latin1_General_CP1_CI_AS
                                                     --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_authorized_flg AS c
                INNER JOIN dbo.ATT_AUTHORIZED_FLG AS d ON c.authorized_flg_cd = d.AUTHORIZED_FLG_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                          --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_prem_flg AS c
                INNER JOIN dbo.ATT_PREM_FLG AS d ON c.prem_flg_cd = d.PREM_FLG_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                    --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_fgu_amount AS c
                INNER JOIN dbo.ATT_FGU_AMOUNT AS d ON c.fgu_amt_cd = d.FGU_AMT_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                      --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_txn_brch AS c
                INNER JOIN dbo.ATT_TXN_BRCH AS d ON c.txn_brch_cd = d.TXN_BRCH_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                    --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_nbr_of_inst AS c
                INNER JOIN dbo.ATT_NBR_OF_INST AS d ON c.nbr_of_inst_cd = d.NBR_OF_INST_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                       --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_auth_by AS c
                INNER JOIN dbo.ATT_AUTH_BY AS d ON c.authorized_by_code = d.AUTHORIZED_BY_CODE COLLATE SQL_Latin1_General_CP1_CI_AS
                                                   --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_prod AS c
                INNER JOIN dbo.ATT_PROD AS d ON c.prod_cd = d.PROD_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_frst_mvmt_lst_mvd AS c
                INNER JOIN dbo.ATT_FRST_MVMT_LST_MVD AS d ON c.frst_mvmt_lst_mvd_cd = d.FRST_MVMT_LST_MVD_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                             --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_txn_origin AS c
                INNER JOIN dbo.ATT_TXN_ORIGIN AS d ON c.txn_origin_cd = d.TXN_ORIGIN_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                      --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_new_renew AS c
                INNER JOIN dbo.ATT_NEW_RENEW AS d ON c.new_renew_cd = d.NEW_RENEW_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                     --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_auth_status AS c
                INNER JOIN dbo.ATT_AUTH_STATUS AS d ON c.auth_status_cd = d.AUTH_STATUS_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                       --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_prod_dept AS c
                INNER JOIN dbo.ATT_PROD_DEPT AS d ON c.prod_dept_cd = d.PROD_DEPT_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                     --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_geo_class AS c
                INNER JOIN dbo.ATT_GEO_CLASS AS d ON c.geo_class_cd = d.GEO_CLASS_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                     --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_txn_type AS c
                INNER JOIN dbo.ATT_TXN_TYPE AS d ON c.txn_type_cd = d.TXN_TYPE_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                    --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_nrtv_grp AS c
                INNER JOIN dbo.ATT_NRTV_GRP AS d ON c.nrtv_grp_cd = d.NRTV_GRP_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                    --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_branch AS c
                INNER JOIN dbo.ATT_BRANCH AS d ON c.branch_cd = d.BRANCH_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                  --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_prod_grp AS c
                INNER JOIN dbo.ATT_PROD_GRP AS d ON c.prod_grp_cd = d.PROD_GRP_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                    --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_ggn_outstanding_type AS c
                INNER JOIN dbo.ATT_GGN_OUTSTANDING_TYPE AS d ON c.ggn_outsng_paymt_cd = d.GGN_OUTSNG_PAYMT_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                              --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_ulu AS c
                INNER JOIN dbo.ATT_ULU AS d ON c.ulu_cd = d.ULU_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                               --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_nyftz AS c
                INNER JOIN dbo.ATT_NYFTZ AS d ON c.nyftz_code = d.NYFTZ_CODE COLLATE SQL_Latin1_General_CP1_CI_AS
                                                 --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_brch_grp AS c
                INNER JOIN dbo.ATT_BRCH_GRP AS d ON c.brchgrp_cd = d.BRCHGRP_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                    --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_puc AS c
                INNER JOIN dbo.ATT_PUC AS d ON c.puc_cd = d.PUC_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                               --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_gross_ri AS c
                INNER JOIN dbo.ATT_GROSS_RI AS d ON c.gross_ri_cd = d.GROSS_RI_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                    --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_uw AS c
                INNER JOIN dbo.ATT_UW AS d ON c.uw_cd = d.UW_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                              --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_origin_brch AS c
                INNER JOIN dbo.ATT_ORIGIN_BRCH AS d ON c.origin_brch_cd = d.ORIGIN_BRCH_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                       --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_reason AS c
                INNER JOIN dbo.ATT_REASON AS d ON c.reason_cd = d.REASON_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                  --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_highlvl_brkrgrp AS c
                INNER JOIN dbo.ATT_HIGHLVL_BRKRGRP AS d ON c.highlvl_brkrgrp_cd = d.HIGHLVL_BRKRGRP_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                           --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_u_a AS c
                INNER JOIN dbo.ATT_U_A AS d ON c.u_a_cd = d.U_A_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                               --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_orign_brkr AS c
                INNER JOIN dbo.ATT_ORIGN_BRKR AS d ON c.orign_brkr_cd = d.ORIGN_BRKR_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                      --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_brkrgrp AS c
                INNER JOIN dbo.ATT_BRKRGRP AS d ON c.brkrgrp_cd = d.BRKRGRP_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                   --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_reassrd AS c
                INNER JOIN dbo.ATT_REASSRD AS d ON c.reassrd_code = d.REASSRD_CODE COLLATE SQL_Latin1_General_CP1_CI_AS
                                                   --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_hndl_brnch AS c
                INNER JOIN dbo.ATT_HNDL_BRNCH AS d ON c.hndl_brnch_cd = d.HNDL_BRNCH_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                      --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_orig_brkr AS c
                INNER JOIN dbo.ATT_ORIG_BRKR AS d ON c.orig_brkr_cd = d.ORIG_BRKR_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                     --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_renew_bus AS c
                INNER JOIN dbo.ATT_RENEW_BUS AS d ON c.renew_bus_cd = d.RENEW_BUS_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                     --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_insrd AS c
                INNER JOIN dbo.ATT_INSRD AS d ON c.insrd_cd = d.INSRD_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                 --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_orig_curr AS c
                INNER JOIN dbo.ATT_ORIG_CURR AS d ON c.orig_curr_cd = d.ORIG_CURR_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                     --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_rev_cd AS c
                INNER JOIN dbo.ATT_REV_CD AS d ON c.rev_cd_cd = d.REV_CD_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                  --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_inst_freq AS c
                INNER JOIN dbo.ATT_INST_FREQ AS d ON c.inst_freq_cd = d.INST_FREQ_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                     --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_OS_STATUS AS c
                INNER JOIN dbo.ATT_OS_STATUS AS d ON c.OS_STATUS_cd = d.OS_STATUS_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                     --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_canc_term AS c
                INNER JOIN dbo.ATT_CANC_TERM AS d ON c.canc_term_cd = d.CANC_TERM_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                     --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_rev_cd_grouping AS c
                INNER JOIN dbo.ATT_REV_CD_GROUPING AS d ON c.rev_cd_grouping_cd = d.REV_CD_GROUPING_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                           --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_intgrtd_occ AS c
                INNER JOIN dbo.ATT_INTGRTD_OCC AS d ON c.intgrtd_occ_cd = d.INTGRTD_OCC_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                       --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_OUTSTANDING_PAYMENT AS c
                INNER JOIN dbo.ATT_OUTSTANDING_PAYMENT AS d ON c.OUTSNG_PAYMT_CD = d.OUTSNG_PAYMT_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                              --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_captive AS c
                INNER JOIN dbo.ATT_CAPTIVE AS d ON c.captive_cd = d.CAPTIVE_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                   --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_risk_loc_ctry AS c
                INNER JOIN dbo.ATT_RISK_LOC_CTRY AS d ON c.risk_loc_ctry_cd = d.RISK_LOC_CTRY_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                         --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_inwd_otwd AS c
                INNER JOIN dbo.ATT_INWD_OTWD AS d ON c.inwd_otwd_cd = d.INWD_OTWD_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                     --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_paid_amt AS c
                INNER JOIN dbo.ATT_PAID_AMT AS d ON c.paid_amt_cd = d.PAID_AMT_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                    --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_risk_loc_reg AS c
                INNER JOIN dbo.ATT_RISK_LOC_REG AS d ON c.risk_loc_reg_cd = d.RISK_LOC_REG_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                        --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_jrnl AS c
                INNER JOIN dbo.ATT_JRNL AS d ON c.jrnl_cd = d.JRNL_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_part AS c
                INNER JOIN dbo.ATT_PART AS d ON c.part_cd = d.PART_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_claim_mvmt_type_2 AS c
                INNER JOIN dbo.ATT_CLAIM_MVMT_TYPE_2 AS d ON c.clm_mvmt_typ2_cd = d.CLM_MVMT_TYP2_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                             --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_risk_loc_st AS c
                INNER JOIN dbo.ATT_RISK_LOC_ST AS d ON c.risk_loc_st_cd = d.RISK_LOC_ST_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                       --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_lb AS c
                INNER JOIN dbo.ATT_LB AS d ON c.lb_cd = d.LB_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                              --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_claim_payment_authori AS c
                INNER JOIN dbo.ATT_CLAIM_PAYMENT_AUTHORI AS d ON c.claim_payment_authori_cd = d.CLAIM_PAYMENT_AUTHORISER_ COLLATE SQL_Latin1_General_CP1_CI_AS
                                                              --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_ri_attachment_sequenc AS c
                INNER JOIN dbo.ATT_RI_ATTACHMENT_SEQUENC AS d ON c.ri_attach_seq_cd = d.RI_ATTACH_SEQ_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                              --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_lob AS c
                INNER JOIN dbo.ATT_LOB AS d ON c.lob_cd = d.LOB_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                               --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_acct_brch AS c
                INNER JOIN dbo.ATT_ACCT_BRCH AS d ON c.acct_brch_cd = d.ACCT_BRCH_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                     --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_rsc AS c
                INNER JOIN dbo.ATT_RSC AS d ON c.rsc_cd = d.RSC_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                               --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_lossadjuster AS c
                INNER JOIN dbo.ATT_LOSSADJUSTER AS d ON c.lossadjuster_code = d.LOSSADJUSTER_CODE COLLATE SQL_Latin1_General_CP1_CI_AS
                                                        --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_acct_mstr AS c
                INNER JOIN dbo.ATT_ACCT_MSTR AS d ON c.acct_mstr_cd = d.ACCT_MSTR_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                     --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_plcy_cov_type AS c
                INNER JOIN dbo.ATT_PLCY_COV_TYPE AS d ON c.plcy_cov_type_cd = d.PLCY_COV_TYPE_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                         --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_clm_hndlr AS c
                INNER JOIN dbo.ATT_CLM_HNDLR AS d ON c.clm_hndlr_cd = d.CLM_HNDLR_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                     --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_sbrgtn AS c
                INNER JOIN dbo.ATT_SBRGTN AS d ON c.sbrgtn_cd = d.SBRGTN_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                  --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_loss_cause AS c
                INNER JOIN dbo.ATT_LOSS_CAUSE AS d ON c.loss_cause_cd = d.LOSS_CAUSE_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                      --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_acc_seq AS c
                INNER JOIN dbo.ATT_ACC_SEQ AS d ON c.acc_seq_cd = d.ACC_SEQ_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                   --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_plcy_form AS c
                INNER JOIN dbo.ATT_PLCY_FORM AS d ON c.plcy_form_cd = d.PLCY_FORM_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                     --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_scnd_mvmt_lst_mvd AS c
                INNER JOIN dbo.ATT_SCND_MVMT_LST_MVD AS d ON c.scnd_mvmt_lst_mvd_cd = d.SCND_MVMT_LST_MVD_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                             --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
		
		UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_pymnt_typ AS c
                INNER JOIN dbo.att_pymnt_typ AS d ON c.pymnt_typ_cd = d.pymnt_typ_cd COLLATE SQL_Latin1_General_CP1_CI_AS
                                                             --AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
		
--Step 2: Update null OLD_BE_ID of cognos.att_ tables with 'P.'+ be_id

        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_actn AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_ACTN AS d
                             WHERE  c.actn_cd = d.ACTN_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_plcy_intrnl_stat AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_PLCY_INTRNL_STAT AS d
                             WHERE  c.plcy_intrnl_stat_cd = d.PLCY_INTRNL_STAT_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_clm_stat AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_CLM_STAT AS d
                             WHERE  c.clm_status_cd = d.CLM_STATUS_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_sect AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_SECT AS d
                             WHERE  c.sect_cd = d.SECT_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_loss_anal3 AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_LOSS_ANAL3 AS d
                             WHERE  c.loss_anal3_cd = d.LOSS_ANAL3_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_alloc_bal_level AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_ALLOC_BAL_LEVEL AS d
                             WHERE  c.alloc_bal_level_cd = d.ALLOC_BAL_LEVEL_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_plcy_lob AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_PLCY_LOB AS d
                             WHERE  c.plcy_lob_cd = d.PLCY_LOB_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_clm_typ AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_CLM_TYP AS d
                             WHERE  c.clm_type_cd = d.CLM_TYPE_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_sett_comp AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_SETT_COMP AS d
                             WHERE  c.sett_comp_cd = d.SETT_COMP_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_loss_anal4 AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_LOSS_ANAL4 AS d
                             WHERE  c.loss_anal4_cd = d.LOSS_ANAL4_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_alloc_mthd AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_ALLOC_MTHD AS d
                             WHERE  c.alloc_mthd_cd = d.ALLOC_MTHD_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_plcy_puc AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_PLCY_PUC AS d
                             WHERE  c.plcy_puc_cd = d.PLCY_PUC_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_clm_usr AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_CLM_USR AS d
                             WHERE  c.clm_usr_cd = d.CLM_USR_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_skeleton_risk_flg AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_SKELETON_RISK_FLG AS d
                             WHERE  c.skeleton_risk_flg_cd = d.SKELETON_RISK_FLG_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_loss_area AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_LOSS_AREA AS d
                             WHERE  c.loss_area_cd = d.LOSS_AREA_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_alloc_sess_sts AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_ALLOC_SESS_STS AS d
                             WHERE  c.alloc_sess_sts_cd = d.ALLOC_SESS_STS_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_plcy_rec_type AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_PLCY_REC_TYPE AS d
                             WHERE  c.plcy_rec_type_cd = d.PLCY_REC_TYPE_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_const AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_CONST AS d
                             WHERE  c.const_cd = d.CONST_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_subj AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_SUBJ AS d
                             WHERE  c.subj_cd = d.SUBJ_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_lvl1_cat AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_LVL1_CAT AS d
                             WHERE  c.lvl1_cat_cd = d.LVL1_CAT_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_alloc_src AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_ALLOC_SRC AS d
                             WHERE  c.alloc_src_cd = d.ALLOC_SRC_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;

        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_thrd_mvmt_lst_mvd AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_THRD_MVMT_LST_MVD AS d
                             WHERE  c.thrd_mvmt_lst_mvd_cd = d.THRD_MVMT_LST_MVD_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_lvl2_cat AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_LVL2_CAT AS d
                             WHERE  c.lvl2_cat_cd = d.LVL2_CAT_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_loss_anal2 AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_LOSS_ANAL2 AS d
                             WHERE  c.loss_anal2_cd = d.LOSS_ANAL2_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_alloc_status AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_ALLOC_STATUS AS d
                             WHERE  c.alloc_cd = d.ALLOC_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;

        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_ctry_of_orig AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_CTRY_OF_ORIG AS d
                             WHERE  c.ctry_of_orig_cd = d.CTRY_OF_ORIG_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_transaction_aslob AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_TRANSACTION_ASLOB AS d
                             WHERE  c.transaction_aslob_code = d.TRANSACTION_ASLOB_CODE COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_lvl3_cat AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_LVL3_CAT AS d
                             WHERE  c.lvl3_cat_cd = d.LVL3_CAT_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_AMOUNT_RETAINED_FLAG AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_AMOUNT_RETAINED_FLAG AS d
                             WHERE  c.AMOUNT_RETAINED_FLAG_CODE = d.AMOUNT_RETAINED_FLAG_CODE COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_plcy_stat AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_PLCY_STAT AS d
                             WHERE  c.plcy_stat_cd = d.PLCY_STAT_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_dnl_rsn AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_DNL_RSN AS d
                             WHERE  c.dnl_rsn_cd = d.DNL_RSN_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;

        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_masterclass1 AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_MASTERCLASS1 AS d
                             WHERE  c.masterclass1_cd = d.MASTERCLASS1_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_aslob AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_ASLOB AS d
                             WHERE  c.aslob_code = d.ASLOB_CODE COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_plcy_term AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_PLCY_TERM AS d
                             WHERE  c.plcy_term_cd = d.PLCY_TERM_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_dt_loss_qual AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_DT_LOSS_QUAL AS d
                             WHERE  c.dt_loss_qual_cd = d.DT_LOSS_QUAL_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_mjr_ac_type AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_MJR_AC_TYPE AS d
                             WHERE  c.mjr_ac_type_cd = d.MJR_AC_TYPE_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;

        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_assmd_direct AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_ASSMD_DIRECT AS d
                             WHERE  c.assmd_direct_cd = d.ASSMD_DIRECT_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_plcy_type AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_PLCY_TYPE AS d
                             WHERE  c.plcy_type_cd = d.PLCY_TYPE_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_ech AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_ECH AS d
                             WHERE  c.ech_cd = d.ECH_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE
									 )
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_transaction_insurer AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_TRANSACTION_INSURER AS d
                             WHERE  c.transaction_insurer_code = d.TRANSACTION_INSURER_CODE COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE
									 )
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_mnr_ac_type AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_MNR_AC_TYPE AS d
                             WHERE  c.mnr_ac_type_cd = d.MNR_AC_TYPE_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;

        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_preallocation_group AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_PREALLOCATION_GROUP AS d
                             WHERE  c.preallocation_group_code = d.PREALLOCATION_GROUP_CODE COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_ent_usr AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_ENT_USR AS d
                             WHERE  c.ent_usr_cd = d.ENT_USR_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_transaction_lob AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_TRANSACTION_LOB AS d
                             WHERE  c.transaction_line_of_busin = d.TRANSACTION_LINE_OF_BUSIN COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_narrative AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_NARRATIVE AS d
                             WHERE  c.narrative_code = d.NARRATIVE_CODE COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_authorized_flg AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_AUTHORIZED_FLG AS d
                             WHERE  c.authorized_flg_cd = d.AUTHORIZED_FLG_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_prem_flg AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_PREM_FLG AS d
                             WHERE  c.prem_flg_cd = d.PREM_FLG_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_fgu_amount AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_FGU_AMOUNT AS d
                             WHERE  c.fgu_amt_cd = d.FGU_AMT_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_txn_brch AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_TXN_BRCH AS d
                             WHERE  c.txn_brch_cd = d.TXN_BRCH_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_nbr_of_inst AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_NBR_OF_INST AS d
                             WHERE  c.nbr_of_inst_cd = d.NBR_OF_INST_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_auth_by AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_AUTH_BY AS d
                             WHERE  c.authorized_by_code = d.AUTHORIZED_BY_CODE COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_prod AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_PROD AS d
                             WHERE  c.prod_cd = d.PROD_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_frst_mvmt_lst_mvd AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_FRST_MVMT_LST_MVD AS d
                             WHERE  c.frst_mvmt_lst_mvd_cd = d.FRST_MVMT_LST_MVD_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_txn_origin AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_TXN_ORIGIN AS d
                             WHERE  c.txn_origin_cd = d.TXN_ORIGIN_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_new_renew AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_NEW_RENEW AS d
                             WHERE  c.new_renew_cd = d.NEW_RENEW_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_auth_status AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_AUTH_STATUS AS d
                             WHERE  c.auth_status_cd = d.AUTH_STATUS_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_prod_dept AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_PROD_DEPT AS d
                             WHERE  c.prod_dept_cd = d.PROD_DEPT_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_geo_class AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_GEO_CLASS AS d
                             WHERE  c.geo_class_cd = d.GEO_CLASS_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_txn_type AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_TXN_TYPE AS d
                             WHERE  c.txn_type_cd = d.TXN_TYPE_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_nrtv_grp AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_NRTV_GRP AS d
                             WHERE  c.nrtv_grp_cd = d.NRTV_GRP_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_branch AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_BRANCH AS d
                             WHERE  c.branch_cd = d.BRANCH_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_prod_grp AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_PROD_GRP AS d
                             WHERE  c.prod_grp_cd = d.PROD_GRP_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_ggn_outstanding_type AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_GGN_OUTSTANDING_TYPE AS d
                             WHERE  c.ggn_outsng_paymt_cd = d.GGN_OUTSNG_PAYMT_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_ulu AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_ULU AS d
                             WHERE  c.ulu_cd = d.ULU_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_nyftz AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_NYFTZ AS d
                             WHERE  c.nyftz_code = d.NYFTZ_CODE COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_brch_grp AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_BRCH_GRP AS d
                             WHERE  c.brchgrp_cd = d.BRCHGRP_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_puc AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_PUC AS d
                             WHERE  c.puc_cd = d.PUC_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_gross_ri AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_GROSS_RI AS d
                             WHERE  c.gross_ri_cd = d.GROSS_RI_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_uw AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_UW AS d
                             WHERE  c.uw_cd = d.UW_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_origin_brch AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_ORIGIN_BRCH AS d
                             WHERE  c.origin_brch_cd = d.ORIGIN_BRCH_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_reason AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_REASON AS d
                             WHERE  c.reason_cd = d.REASON_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_highlvl_brkrgrp AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_HIGHLVL_BRKRGRP AS d
                             WHERE  c.highlvl_brkrgrp_cd = d.HIGHLVL_BRKRGRP_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_u_a AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_U_A AS d
                             WHERE  c.u_a_cd = d.U_A_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_orign_brkr AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_ORIGN_BRKR AS d
                             WHERE  c.orign_brkr_cd = d.ORIGN_BRKR_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_brkrgrp AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_BRKRGRP AS d
                             WHERE  c.brkrgrp_cd = d.BRKRGRP_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_reassrd AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_REASSRD AS d
                             WHERE  c.reassrd_code = d.REASSRD_CODE COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_hndl_brnch AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_HNDL_BRNCH AS d
                             WHERE  c.hndl_brnch_cd = d.HNDL_BRNCH_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_orig_brkr AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_ORIG_BRKR AS d
                             WHERE  c.orig_brkr_cd = d.ORIG_BRKR_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_renew_bus AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_RENEW_BUS AS d
                             WHERE  c.renew_bus_cd = d.RENEW_BUS_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_insrd AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_INSRD AS d
                             WHERE  c.insrd_cd = d.INSRD_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_orig_curr AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_ORIG_CURR AS d
                             WHERE  c.orig_curr_cd = d.ORIG_CURR_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_rev_cd AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_REV_CD AS d
                             WHERE  c.rev_cd_cd = d.REV_CD_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_inst_freq AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_INST_FREQ AS d
                             WHERE  c.inst_freq_cd = d.INST_FREQ_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_OS_STATUS AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_OS_STATUS AS d
                             WHERE  c.OS_STATUS_cd = d.OS_STATUS_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_canc_term AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_CANC_TERM AS d
                             WHERE  c.canc_term_cd = d.CANC_TERM_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_rev_cd_grouping AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_REV_CD_GROUPING AS d
                             WHERE  c.rev_cd_grouping_cd = d.REV_CD_GROUPING_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_intgrtd_occ AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_INTGRTD_OCC AS d
                             WHERE  c.intgrtd_occ_cd = d.INTGRTD_OCC_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_OUTSTANDING_PAYMENT AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_OUTSTANDING_PAYMENT AS d
                             WHERE  c.OUTSNG_PAYMT_CD = d.OUTSNG_PAYMT_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_captive AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_CAPTIVE AS d
                             WHERE  c.captive_cd = d.CAPTIVE_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_risk_loc_ctry AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_RISK_LOC_CTRY AS d
                             WHERE  c.risk_loc_ctry_cd = d.RISK_LOC_CTRY_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_inwd_otwd AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_INWD_OTWD AS d
                             WHERE  c.inwd_otwd_cd = d.INWD_OTWD_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_paid_amt AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_PAID_AMT AS d
                             WHERE  c.paid_amt_cd = d.PAID_AMT_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_risk_loc_reg AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_RISK_LOC_REG AS d
                             WHERE  c.risk_loc_reg_cd = d.RISK_LOC_REG_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_jrnl AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_JRNL AS d
                             WHERE  c.jrnl_cd = d.JRNL_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_part AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_PART AS d
                             WHERE  c.part_cd = d.PART_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_claim_mvmt_type_2 AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_CLAIM_MVMT_TYPE_2 AS d
                             WHERE  c.clm_mvmt_typ2_cd = d.CLM_MVMT_TYP2_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_risk_loc_st AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_RISK_LOC_ST AS d
                             WHERE  c.risk_loc_st_cd = d.RISK_LOC_ST_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_lb AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_LB AS d
                             WHERE  c.lb_cd = d.LB_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_claim_payment_authori AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_CLAIM_PAYMENT_AUTHORI AS d
                             WHERE  c.claim_payment_authori_cd = d.CLAIM_PAYMENT_AUTHORISER_ COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_ri_attachment_sequenc AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_RI_ATTACHMENT_SEQUENC AS d
                             WHERE  c.ri_attach_seq_cd = d.RI_ATTACH_SEQ_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE
									 )
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_lob AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_LOB AS d
                             WHERE  c.lob_cd = d.LOB_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_acct_brch AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_ACCT_BRCH AS d
                             WHERE  c.acct_brch_cd = d.ACCT_BRCH_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;

        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_rsc AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_RSC AS d
                             WHERE  c.rsc_cd = d.RSC_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_lossadjuster AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_LOSSADJUSTER AS d
                             WHERE  c.lossadjuster_code = d.LOSSADJUSTER_CODE COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_acct_mstr AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_ACCT_MSTR AS d
                             WHERE  c.acct_mstr_cd = d.ACCT_MSTR_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_plcy_cov_type AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_PLCY_COV_TYPE AS d
                             WHERE  c.plcy_cov_type_cd = d.PLCY_COV_TYPE_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_clm_hndlr AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_CLM_HNDLR AS d
                             WHERE  c.clm_hndlr_cd = d.CLM_HNDLR_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_sbrgtn AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_SBRGTN AS d
                             WHERE  c.sbrgtn_cd = d.SBRGTN_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_loss_cause AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_LOSS_CAUSE AS d
                             WHERE  c.loss_cause_cd = d.LOSS_CAUSE_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_acc_seq AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_ACC_SEQ AS d
                             WHERE  c.acc_seq_cd = d.ACC_SEQ_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_plcy_form AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_PLCY_FORM AS d
                             WHERE  c.plcy_form_cd = d.PLCY_FORM_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_scnd_mvmt_lst_mvd AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.ATT_SCND_MVMT_LST_MVD AS d
                             WHERE  c.scnd_mvmt_lst_mvd_cd = d.SCND_MVMT_LST_MVD_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;
		
		UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_pymnt_typ AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.att_pymnt_typ AS d
                             WHERE  c.pymnt_typ_cd = d.pymnt_typ_cd COLLATE SQL_Latin1_General_CP1_CI_AS
                                    --AND c.end_date = d.END_DATE 
									)
                AND c.be_id > 1;

-- End of update cognos att table(s)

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


