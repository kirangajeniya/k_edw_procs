-- Database: EDW_Staging
-- Schema: premium_lb
-- Procedure: usp_load_AccountMaster


CREATE PROCEDURE premium_lb.[usp_load_AccountMaster]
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

        /*delete table before load*/
		TRUNCATE TABLE EDW_Staging.premium_lb.AccountMaster;
		
		INSERT INTO EDW_Staging.premium_lb.AccountMaster
		(
			ACCT_MST_CD,
			ACCT_MST_NAME,
			ACCT_CD,
			SUB_ACCT_CD,
			MJR_AC_TYPE_CD,
			MNR_AC_TYPE_CD,
			ACCT_BRANCH_CD
		)
		SELECT DISTINCT
			'PLB' + s.Sun6_AccountCode AS ACCT_MST_CD,
			s.Sun6_Accountname AS ACCT_MST_NAME,
			s.Sun6_AccountCode AS ACCT_CD,
			'-9999' AS SUB_ACCT_CD,
			'B/S' AS MJR_AC_TYPE_CD,
			'BNK' AS MNR_AC_TYPE_CD,
			'LABUAN' AS ACCT_BRANCH_CD
		FROM DM_DataStandard.premium.map_sun6_glcodes s
		WHERE s.source_key = 6
		ORDER BY 1
		
		--Grouped under (B/S and BNK) Major & Minor Account type
		--'PLB29242','PLB70301,'PLB61301','PLB61601','PLB52008','PLB29205'


		UPDATE EDW_Staging.premium_lb.AccountMaster
		SET		MJR_AC_TYPE_CD = 'P&L',
				MNR_AC_TYPE_CD = 'REV'
		WHERE ACCT_MST_CD IN ( 'PLB14001', 'PLB16702', 'PLB23001', 'PLB26404', 'PLB26415','PLB52020' );


		UPDATE	EDW_Staging.premium_lb.AccountMaster
		SET		MJR_AC_TYPE_CD = 'P&L',
				MNR_AC_TYPE_CD = 'REV'
		WHERE	ACCT_MST_CD IN ( 'PLB40101', 'PLB40301', 'PLB44301', 'PLB50101', 'PLB50301', 'PLB52001' );

		INSERT INTO EDW_Staging.premium_lb.AccountMaster
		(
			ACCT_MST_CD,
			ACCT_MST_NAME,
			ACCT_CD,
			SUB_ACCT_CD,
			MJR_AC_TYPE_CD,
			MNR_AC_TYPE_CD,
			ACCT_BRANCH_CD
		)
		SELECT	DISTINCT
				'PLB'+ a.acno AS ACCT_MST_CD,
				x.name AS ACCT_MST_NAME,
				g.Sun6_AccountCode AS ACCT_CD,
				'-9999' AS SUB_ACCT_CD,
				'B/S' AS MJR_AC_TYPE_CD,
				'BRK' AS MNR_AC_TYPE_CD,
				'LABUAN' AS ACCT_BRANCH_CD
		FROM	AW_SRC.premium_labuan.acm001 a
				INNER JOIN AW_SRC.premium_labuan.sym100 AS s				ON s.tabcod = 'U003'				   AND s.itmcod = a.trangp
				LEFT JOIN DM_DataStandard.premium.map_sun6_glcodes g ON g.Premium_AccountCode = a.ac1 AND g.source_key = 6
				LEFT JOIN AW_SRC.premium_labuan.xmm600 AS x	ON x.acno = a.acno
		WHERE	s.itmdes IN ( 'Premium & Commission', 'Claims' )
				AND 'PLB'+ a.acno NOT IN (SELECT ACCT_MST_CD FROM EDW_Staging.premium_lb.AccountMaster)

		/*Gather info for etl_controller*/
			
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
