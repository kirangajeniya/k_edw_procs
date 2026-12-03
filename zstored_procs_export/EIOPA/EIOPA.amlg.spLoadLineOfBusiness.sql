-- Database: EIOPA
-- Schema: amlg
-- Procedure: spLoadLineOfBusiness


CREATE PROCEDURE [amlg].[spLoadLineOfBusiness]
	(
		@intAuditKey INT,
		@dtPeriodStart DATETIME,
		@dtPeriodEnd DATETIME
	)
AS

	/*****************************************************************************
	**		Name:	[amlg].[spLoad*]
	**		Desc:	This proc loads data into
	**          EIOPA.amlg.*
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		2019-07-04	Max Hill			Adding to dbo.etl_controller
	**		2020-09-01	Colin Daley			EDW-5762 replacing SUN source query with EDW source
	******************************************************************************/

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
		@vs_object_name VARCHAR(50);
	
SELECT	@vn_error = 0,
		@vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID),
		@vn_rows_processed = 0,
		@vdt_process_start_datetime = CURRENT_TIMESTAMP,
		@vdt_data_datetime = @dtPeriodEnd

BEGIN TRY 
	BEGIN TRANSACTION 
		--------------------------------------------------------------------------------------------

		INSERT INTO [amlg].[dimLineOfBusiness]
		(
			[LineOfBusiness],
			[LineOfBusinessCode],
			[InsertAuditKey],
			[IsCurrent],
			[HashValue]
		)
		SELECT  
			src.[LineOfBusiness],
			src.[LineOfBusinessCode],
			@intAuditKey,
			1,
			src.[HashValue]
		FROM 
		(
			SELECT  
				stg.[LineOfBusiness],
				stg.[LineOfBusinessCode],
				CONVERT(VARCHAR(36), HASHBYTES('SHA1',
							ISNULL(UPPER(stg.[LineOfBusiness]), '') + '|' +
							ISNULL(UPPER(stg.[LineOfBusinessCode]), '')
						)) [HashValue]
			FROM 
			(				    
				SELECT DISTINCT MAX(CONVERT(VARCHAR(255), CASE
											WHEN mp.PLCY_PROD_DEPT_CD= 'P1' AND mp.PLCY_LOB_CD IN ('RET') THEN 'Retail Property'
											WHEN mp.PLCY_PROD_DEPT_CD= 'P1' AND mp.PLCY_LOB_CD IN ('GEN','INT') THEN 'International General Property'
				--                            WHEN mp.PLCY_PROD_DEPT_CD= 'P1' AND mp.PLCY_LOB_CD IN ('INT') THEN 'INT'
											WHEN mp.PLCY_PROD_DEPT_CD= 'P1' AND mp.PLCY_LOB_CD IN ('ENER','P1ENAR','P1END') THEN 'Energy'
											WHEN mp.PLCY_PROD_DEPT_CD= 'P1' AND mp.PLCY_LOB_CD = 'TRSM' THEN 'Terrorism'
											WHEN mp.PLCY_PROD_DEPT_CD= 'P1' AND mp.PLCY_LOB_CD = 'FGP' THEN 'Fronted General Property'
											WHEN mp.PLCY_PROD_DEPT_CD= 'P1' AND ap.POLICY_SOURCE = 'DRAGON' THEN 'International General Property'
											WHEN mp.PLCY_PROD_DEPT_CD= 'P1' AND ap.ACTUARIAL_LOB LIKE '%Property%' THEN 'International General Property'
											WHEN mp.PLCY_PROD_DEPT_CD= 'P1' AND ap.ACTUARIAL_LOB LIKE '% GP%' THEN 'International General Property'
											WHEN mp.PLCY_PROD_DEPT_CD= 'P1' AND ap.ACTUARIAL_LOB LIKE '%Energy%' THEN 'Energy'
											ELSE    RTRIM(mp.PLCY_PROD_DEPT_NAME )
											END))  COLLATE DATABASE_DEFAULT [LineOfBusiness],
								CONVERT(VARCHAR(255), CASE
											WHEN mp.PLCY_PROD_DEPT_CD= 'P1' AND mp.PLCY_LOB_CD IN ('RET') THEN 'RET'
											WHEN mp.PLCY_PROD_DEPT_CD= 'P1' AND mp.PLCY_LOB_CD IN ('GEN','INT') THEN 'GEN'
				--                            WHEN mp.PLCY_PROD_DEPT_CD= 'P1' AND mp.PLCY_LOB_CD IN ('INT') THEN 'INT'
											WHEN mp.PLCY_PROD_DEPT_CD= 'P1' AND mp.PLCY_LOB_CD IN ('ENER','P1ENAR','P1END') THEN 'ENER'
											WHEN mp.PLCY_PROD_DEPT_CD= 'P1' AND mp.PLCY_LOB_CD = 'TRSM' THEN 'TRSM'
											WHEN mp.PLCY_PROD_DEPT_CD= 'P1' AND mp.PLCY_LOB_CD = 'FGP' THEN 'FGP'
											WHEN mp.PLCY_PROD_DEPT_CD= 'P1' AND ap.POLICY_SOURCE = 'DRAGON' THEN 'GEN'
											WHEN mp.PLCY_PROD_DEPT_CD= 'P1' AND ap.ACTUARIAL_LOB LIKE '%Property%' THEN 'GEN'
											WHEN mp.PLCY_PROD_DEPT_CD= 'P1' AND ap.ACTUARIAL_LOB LIKE '% GP%' THEN 'GEN'
											WHEN mp.PLCY_PROD_DEPT_CD= 'P1' AND ap.ACTUARIAL_LOB LIKE '%Energy%' THEN 'ENER'
											ELSE    RTRIM(mp.PLCY_PROD_DEPT_CD)
											END) COLLATE DATABASE_DEFAULT [LineOfBusinessCode]
				FROM [EDW_PREPROD].[dbo].[MAP_POLICY_DIRECT] mp
				LEFT JOIN [EDW_PREPROD].[dbo].[ATT_PLCY_EDW] ap ON ap.MSTR_PLCY_CD = mp.MSTR_PLCY_CD
				-- Group max LineofBusiness by the LineOfBusinessCode
				GROUP BY CASE WHEN mp.PLCY_PROD_DEPT_CD= 'P1' AND mp.PLCY_LOB_CD IN ('RET') THEN 'RET'
							WHEN mp.PLCY_PROD_DEPT_CD= 'P1' AND mp.PLCY_LOB_CD IN ('GEN','INT') THEN 'GEN'
							--      WHEN mp.PLCY_PROD_DEPT_CD= 'P1' AND mp.PLCY_LOB_CD IN ('INT') THEN 'INT'
							WHEN mp.PLCY_PROD_DEPT_CD= 'P1' AND mp.PLCY_LOB_CD IN ('ENER','P1ENAR','P1END') THEN 'ENER'
							WHEN mp.PLCY_PROD_DEPT_CD= 'P1' AND mp.PLCY_LOB_CD = 'TRSM' THEN 'TRSM'
							WHEN mp.PLCY_PROD_DEPT_CD= 'P1' AND mp.PLCY_LOB_CD = 'FGP' THEN 'FGP'
							WHEN mp.PLCY_PROD_DEPT_CD= 'P1' AND ap.POLICY_SOURCE = 'DRAGON' THEN 'GEN'
							WHEN mp.PLCY_PROD_DEPT_CD= 'P1' AND ap.ACTUARIAL_LOB LIKE '%Property%' THEN 'GEN'
							WHEN mp.PLCY_PROD_DEPT_CD= 'P1' AND ap.ACTUARIAL_LOB LIKE '% GP%' THEN 'GEN'
							WHEN mp.PLCY_PROD_DEPT_CD= 'P1' AND ap.ACTUARIAL_LOB LIKE '%Energy%' THEN 'ENER'
						 ELSE    RTRIM(mp.PLCY_PROD_DEPT_CD)
						 END
			) stg
		) src
		WHERE NOT EXISTS
		(
			SELECT	1
			FROM	[amlg].[dimLineOfBusiness] trg
			WHERE	trg.[LineOfBusinessCode] = src.[LineOfBusinessCode]
			AND		trg.[HashValue] = src.[HashValue]
			AND		trg.[IsCurrent] = 1
		)
		
		SET @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG()

		UPDATE	old
		SET		old.[IsCurrent] = 0,
				old.[UpdateAuditKey] = @intAuditKey
		FROM	[amlg].[dimLineOfBusiness] old
		JOIN	[amlg].[dimLineOfBusiness] new ON old.[LineOfBusinessCode] = new.[LineOfBusinessCode] AND new.[InsertAuditKey] = @intAuditKey AND NOT old.[InsertAuditKey] = @intAuditKey
		WHERE	old.[IsCurrent] = 1
		
		--------------------------------------------------------------------------------------------
		
		SET @vn_last_processed_event_id = SCOPE_IDENTITY()
		SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
		SELECT  @vn_max_event_id =  ETL.dbo.get_day_key(GETDATE()) --ISNULL(@vn_last_processed_event_id, @vn_max_event_id)
                                         
		SELECT @vdt_data_datetime = (SELECT sql_date FROM etl.dbo.DAY WHERE today = 1)    

		/*Update etl_controller:*/
                       
		EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
			@pn_rows_processed = @vn_rows_processed,
			@pdt_data_datetime = @vdt_data_datetime,
			@pdt_process_start_datetime = @vdt_process_start_datetime,
			@pdt_process_end_datetime = @vdt_process_end_datetime,
			@pn_error_number = @vn_error, @ps_comment = NULL,
			@pn_max_processed_event_id = @vn_max_event_id,
			@pn_max_external_event_id  = @vn_max_event_id	
						
    COMMIT TRANSACTION 

END TRY

BEGIN CATCH
        
    IF @@TRANCOUNT > 0 
        BEGIN
            ROLLBACK TRANSACTION ;
        END

    SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
	SET @vs_user_message = ERROR_MESSAGE() ;
    SET @vn_error_severity = ERROR_SEVERITY() ;
    SET @vn_error_state = ERROR_STATE() ;

	/*Update etl_controller:*/

    EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
        @pn_rows_processed = @vn_rows_processed,
        @pdt_process_start_datetime = @vdt_process_start_datetime,
        @pdt_data_datetime = @vdt_data_datetime,
        @pdt_process_end_datetime = @vdt_process_end_datetime,
        @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
        @pn_max_processed_event_id = @vn_max_event_id
            
	/*Log error in error_log table */

    EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
        @object_name = @vs_object_name, @user_message = @vs_user_message,
        @status = 0, @remedy = 'Contact EDW team'

	/*Raise error to SQL Agent*/
	RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

END CATCH	

