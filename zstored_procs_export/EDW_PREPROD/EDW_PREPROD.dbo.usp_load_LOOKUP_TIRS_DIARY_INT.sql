-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_TIRS_DIARY_INT


CREATE PROCEDURE dbo.usp_load_LOOKUP_TIRS_DIARY_INT
AS

/*******************************************************************************
 **  Name:  dbo.usp_load_LOOKUP_TIRS_DIARY
 **  Desc:  This proc loads data into - EDW_PREPROD.dbo.LOOKUP_TIRS_DIARY
 **  
 **  Date        Author             Description
 **  ----------  -----------------  --------------------------------------------
 **  12/11/2017  Paul C             Initial version.  Store TIRS claims with 
                                    diary dates for automated edw reporting
 **  2021-11-10  Stuart Steedman    SD-160116  Added start of month
 **                                 cutoff to ensure old records are excluded
 *******************************************************************************/

SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED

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
        @vs_object_name VARCHAR(50)

SET @vn_error = 0
SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID)
SET @vn_rows_processed = 0
SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

BEGIN TRY

    BEGIN TRANSACTION


    INSERT INTO EDW_PREPROD.dbo.LOOKUP_TIRS_DIARY_INT
    (
        ClaimKey,
        ReinsuredName,
        TreatyName,
        Insured,
        LossDate,
        Claimant,
        TreatyNumber,
        UnderwritingYear,
        CedingClaimRef,
        BrokerClaimRef,
        ClaimCorrespondentName,
        ClaimCorrespondentEmail,
        DiaryDueDate,
        DiaryFrequency,
        LastDate,
        NewDate,
        BrokerName,
        BrokerAddress1,
        BrokerAddress2,
        BrokerAddress3,
        BrokerCity,
        zip_cd,
        state,
        prod_br_key,
        BillingCompany,
        BillingAddress1,
        BillingCity,
        BillingZip,
        BillingState,
        examiner_email,
        examiner_name,
        date_of_last_narrative,
        examiner_position,
        reporting_office_code,
        reporting_office_name
    )
    SELECT CONVERT(VARCHAR(10), clm.clm_key) ClaimKey,
           vpc.full_nm ReinsuredName,
           tm.trty_nm TreatyName,
           clm.insured Insured,
           clm.loss_dt LossDate,
           clm.claimant Claimant,
           CONVERT(VARCHAR(10), tm.trty_no) TreatyNumber,
           tm.und_yr UnderwritingYear,
           clm.ced_clm_ref CedingClaimRef,
           clm.brkr_clm_ref BrokerClaimRef,
           tm.clm_corresp_cntact ClaimCorrespondentName,
           emm.clm_corresp_email ClaimCorrespondentEmail,
           cddlive.diary_due_dt DiaryDueDate,
           cddlive.diary_freq DiaryFrequency,
           DATEADD(DAY, 0 - cddlive.diary_freq, cddlive.diary_due_dt) LastDate,
           DATEADD(DAY, cddlive.diary_freq, cddlive.diary_due_dt) NewDate,
           vpb.full_nm BrokerName,
           vpb.addr_1 BrokerAddress1,
           vpb.addr_2 BrokerAddress2,
           vpb.addr_3 BrokerAddress3,
           vpb.city BrokerCity,
           vpb.zip_cd,
           vpb.state,
           vpb.prod_br_key,
           vbb.full_nm BillingCompany,
           vbb.addr_1 BillingAddress1,
           vbb.city BillingCity,
           vbb.zip_cd BillingZip,
           vbb.state BillingState,
           adu.email AS examiner_email,
           adu.GivenName + ' ' + adu.Surname AS examiner_name,
           ISNULL(dln.date_of_last_narrative, cast('01-jan-1900' AS DATE)) date_of_last_narrative,
           adu.Title AS examiner_position,
           clm.rpt_ofc_cd AS reporting_office_code,
           ro.rpt_ofc_nm AS reporting_office_name
    FROM SRC_TIRS_DB.dbo.claim clm
        INNER JOIN SRC_TIRS_DB.dbo.claim_diary cdd
            ON cdd.clm_key = clm.clm_key
        INNER JOIN SRC_TIRS_DB.dbo.trty_master tm
            ON tm.trty_key = clm.trty_key
        INNER JOIN SRC_TIRS_DB.dbo.vw_producer vpc
            ON vpc.prod_br_key = tm.ceding_co_br_key
        INNER JOIN SRC_TIRS_DB.dbo.vw_producer vpb
            ON vpb.prod_br_key = tm.brkr_br_key
        INNER JOIN SRC_TIRS_DB.dbo.vw_producer vbb
            ON vbb.prod_br_key = clm.payee_br_key
        LEFT OUTER JOIN
        (
            SELECT *
            FROM OPENQUERY
                 (TIRS,
                  'select c.clm_key , max(dms.doc_dt) as date_of_last_narrative from tirsdms dms inner join claim c on dms.clm_key = c.clm_key group by c.clm_key'
                 )
        ) dln
            ON clm.clm_key = dln.clm_key
        LEFT OUTER JOIN
        (
            SELECT *
            FROM OPENQUERY
                 (TIRS, 'select trty_key, clm_corresp_email from trty_master where length(clm_corresp_email)>1 ')
        ) emm
            ON emm.trty_key = tm.trty_key
        LEFT OUTER JOIN
        (
            SELECT *
            FROM OPENQUERY
                 (TIRS,
                  'select cd.clm_key, cd.diary_freq, cd.diary_due_dt from claim_diary cd inner join (select clm_key, max(diary_due_dt) diary_due_dt from claim_diary group by clm_key) cdo on cd.clm_key=cdo.clm_key and cd.diary_due_dt=cdo.diary_due_dt'
                 )
        ) cddlive
            ON clm.clm_key = cddlive.clm_key
        LEFT OUTER JOIN SRC_TIRS_DB.rt.sec_users u
            ON clm.examiner = u.employee_key
        LEFT OUTER JOIN edw_preprod.dbo.LOOKUP_AD_USERS_CURR adu
            ON u.unix_login = adu.NetworkID COLLATE database_default
        LEFT OUTER JOIN EDW_PREPROD.dbo.LOOKUP_TIRS_DIARY_INT b
            ON CONVERT(VARCHAR(10), clm.clm_key) = b.ClaimKey
               AND cddlive.diary_due_dt = b.DiaryDueDate
        LEFT OUTER JOIN src_tirs_db.dbo.xrf_rpt_ofc ro
            ON ro.rpt_ofc_cd = clm.rpt_ofc_cd
    WHERE b.ClaimKey IS NULL
          -- SD-160116 SAS Removed line below as it is redundant by the following line
          -- and cddlive.diary_due_dt is not null-- only add new records for when a last diary date is updated we dont reload the whole table to maintain the reported flag
          -- and cddlive.diary_due_dt <= EOMONTH(getdate())
          -- SD-160116 SAS Added start of month cutoff
          AND cddlive.diary_due_dt
          BETWEEN DATEADD(month, DATEDIFF(month, 0, GETDATE()), 0) AND EOMONTH(GETDATE())
          AND clm.rpt_ofc_cd NOT IN ( '14', '05', '04' ) --exc miami, ny treaty, ny fac
          AND clm.status_flg = 'O' -- open claims only



    /*Gather info for etl_controller*/

    SET @vn_rows_processed = ROWCOUNT_BIG()
    SET @vn_last_processed_event_id = SCOPE_IDENTITY()
    SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
    SELECT @vn_max_event_id = ISNULL(@vn_last_processed_event_id, @vn_max_event_id)

    SELECT @vdt_data_datetime =
    (
        SELECT sql_date FROM etl.dbo.DAY WHERE today = 1
    )

    /*Update etl_controller:*/

    EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
                                       @pn_rows_processed = @vn_rows_processed,
                                       @pdt_data_datetime = @vdt_data_datetime,
                                       @pdt_process_start_datetime = @vdt_process_start_datetime,
                                       @pdt_process_end_datetime = @vdt_process_end_datetime,
                                       @pn_error_number = @vn_error,
                                       @ps_comment = NULL,
                                       @pn_max_processed_event_id = @vn_max_event_id

    COMMIT TRANSACTION

END TRY
BEGIN CATCH

    IF @@TRANCOUNT > 0
    BEGIN
        ROLLBACK TRANSACTION;
    END

    SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

    SET @vs_user_message
        = 'Error: Loading destination_table_name between ' + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
          + CAST(@vn_max_event_id AS VARCHAR) + '.'

    /*Update etl_controller:*/

    EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
                                       @pn_rows_processed = @vn_rows_processed,
                                       @pdt_process_start_datetime = @vdt_process_start_datetime,
                                       @pdt_data_datetime = @vdt_data_datetime,
                                       @pdt_process_end_datetime = @vdt_process_end_datetime,
                                       @pn_error_number = @vn_error,
                                       @ps_comment = @vs_user_message,
                                       @pn_max_processed_event_id = @vn_max_event_id

    /*Log error in error_log table */

    EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
                                  @object_name = @vs_object_name,
                                  @user_message = @vs_user_message,
                                  @status = 0,
                                  @remedy = 'Contact EDW team'

    /*Raise error to SQL Agent*/

    SET @vs_user_message = ERROR_MESSAGE();
    SET @vn_error_severity = ERROR_SEVERITY();
    SET @vn_error_state = ERROR_STATE();

    RAISERROR(@vs_user_message, @vn_error_severity, @vn_error_state)

END CATCH

