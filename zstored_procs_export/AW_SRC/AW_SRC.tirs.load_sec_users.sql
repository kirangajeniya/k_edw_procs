-- Database: AW_SRC
-- Schema: tirs
-- Procedure: load_sec_users

CREATE PROC tirs.load_sec_users

/*
-- Author: 			N Reilly
-- Date:			Mar 15 2011 
-- Description: 	Loads AW_SRC.tirs.sec_users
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
SET @v_process_name = 'load_sec_users'
SET @v_source_name = 'AW_STG.tirs.sec_users'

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

MERGE AW_SRC.tirs.sec_users AS T
	USING
	( SELECT s1.* 
		FROM AW_STG.tirs.sec_users s1 INNER JOIN 
		( SELECT employee_key , unix_login  , MAX(stamp) as stamp FROM AW_STG.tirs.sec_users
		 GROUP BY employee_key , unix_login ) s2 
		 ON s1.employee_key = s2.employee_key AND s1.unix_login = s2.unix_login AND s1.stamp = s2.stamp
		) AS S 
ON (T.employee_key = S.employee_key AND T.unix_login = S.unix_login)
WHEN MATCHED AND T.stamp != S.stamp
THEN UPDATE
	SET 
T.employee_key = S.employee_key , T.approver_key = S.approver_key , T.preparer_key = S.preparer_key , T.alt_preparer_key = S.alt_preparer_key , T.manager_key = S.manager_key , T.stamp = S.stamp , T.employee_num = S.employee_num , T.unix_login = S.unix_login , T.processing_office = S.processing_office , T.full_name = S.full_name , T.active_flag = S.active_flag , T.sec_uw_flg = S.sec_uw_flg , T.dba_access_flg = S.dba_access_flg , T.root_access_flg = S.root_access_flg 
, T.domain_admin_access_flg = S.domain_admin_access_flg , T.prod_id_flg = S.prod_id_flg , T.prod_compile_flg = S.prod_compile_flg , T.sun_t2_cd = S.sun_t2_cd , T.sun_acct_flg = S.sun_acct_flg , T.remote_access_flg = S.remote_access_flg , T.email_access_flg = S.email_access_flg , T.file_access_flg = S.file_access_flg , T.gl_acct_cd = S.gl_acct_cd , T.full_last_name = S.full_last_name , T.full_middle_init = S.full_middle_init , T.ofc_cd = S.ofc_cd , T.manager_flg = S.manager_flg 
, T.address_book_flg = S.address_book_flg , T.sun_t1_cd = S.sun_t1_cd , T.mobile_phone_no = S.mobile_phone_no , T.pager_no = S.pager_no 
, T.home_email = S.home_email , T.home_website = S.home_website , T.notes = S.notes , T.full_first_name = S.full_first_name , T.aig_dept = S.aig_dept , T.assistant = S.assistant , T.department = S.department , T.alt_phone_no = S.alt_phone_no , T.home_phone_no = S.home_phone_no , T.alt_home_phone_no = S.alt_home_phone_no , T.fax_no = S.fax_no , T.first_name = S.first_name , T.last_name = S.last_name , T.office_sec_flg = S.office_sec_flg , T.middle_init = S.middle_init , T.aig_branch = S.aig_branch 
, T.sec_uw_type = S.sec_uw_type , T.sec_examiner_flg = S.sec_examiner_flg , T.sec_title = S.sec_title 
, T.developer_flg = S.developer_flg , T.internet_id = S.internet_id , T.phone_no = S.phone_no 
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(employee_key , approver_key , preparer_key , alt_preparer_key , manager_key , stamp , employee_num , unix_login , processing_office , full_name , active_flag , sec_uw_flg , dba_access_flg , root_access_flg 
, domain_admin_access_flg , prod_id_flg , prod_compile_flg , sun_t2_cd , sun_acct_flg , remote_access_flg , email_access_flg , file_access_flg , gl_acct_cd , full_last_name , full_middle_init , ofc_cd , manager_flg 
, address_book_flg , sun_t1_cd , mobile_phone_no , pager_no 
, home_email , home_website , notes , full_first_name , aig_dept , assistant , department , alt_phone_no , home_phone_no , alt_home_phone_no , fax_no , first_name , last_name , office_sec_flg , middle_init , aig_branch 
, sec_uw_type , sec_examiner_flg , sec_title 
, developer_flg , internet_id , phone_no )
	VALUES
		(S.employee_key , S.approver_key , S.preparer_key , S.alt_preparer_key , S.manager_key , S.stamp , S.employee_num , S.unix_login , S.processing_office , S.full_name , S.active_flag , S.sec_uw_flg , S.dba_access_flg , S.root_access_flg 
, S.domain_admin_access_flg , S.prod_id_flg , S.prod_compile_flg , S.sun_t2_cd , S.sun_acct_flg , S.remote_access_flg , S.email_access_flg , S.file_access_flg , S.gl_acct_cd , S.full_last_name , S.full_middle_init , S.ofc_cd , S.manager_flg 
, S.address_book_flg , S.sun_t1_cd , S.mobile_phone_no , S.pager_no 
, S.home_email , S.home_website , S.notes , S.full_first_name , S.aig_dept , S.assistant , S.department , S.alt_phone_no , S.home_phone_no , S.alt_home_phone_no , S.fax_no , S.first_name , S.last_name , S.office_sec_flg , S.middle_init , S.aig_branch 
, S.sec_uw_type , S.sec_examiner_flg , S.sec_title 
, S.developer_flg , S.internet_id , S.phone_no ) ;

/*Collect values for the etl_contoller:*/
SET @v_rows_processed = ROWCOUNT_BIG()
SET @v_last_processed_event_id = ISNULL(SCOPE_IDENTITY(),@v_last_processed_event_id )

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
