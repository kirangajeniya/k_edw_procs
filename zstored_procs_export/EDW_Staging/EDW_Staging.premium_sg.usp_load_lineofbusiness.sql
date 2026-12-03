-- Database: EDW_Staging
-- Schema: premium_sg
-- Procedure: usp_load_lineofbusiness


CREATE PROCEDURE premium_sg.usp_load_lineofbusiness
AS 

    SET NOCOUNT ON
	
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
        @vs_object_name VARCHAR(50)

    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 
		
		TRUNCATE TABLE EDW_Staging.premium_sg.lineofbusiness;
		TRUNCATE TABLE EDW_Staging.premium_sg.transactionlineofbusiness;

        BEGIN TRANSACTION 
		-- Singapore 
		INSERT  INTO  EDW_Staging.premium_sg.lineofbusiness
				( LineOfBusinessCode ,
				  LineOfBusinessName
				)
				SELECT DISTINCT
						map.EDWSectionCode AS class ,
						LTRIM(RTRIM(LOB.clsdes)) AS clsdes
				FROM    AW_SRC.premium_singapore.xmm016 LOB
						LEFT JOIN DM_DataStandard.premium.MAP_PREMIUM_LOB map ON map.SectionCode = lob.class AND map.Source_key = 5
				WHERE   1 = 1
						AND NOT EXISTS ( SELECT LineOfBusinessCode
										 FROM   EDW_Staging.premium_sg.lineofbusiness lo
										 WHERE  map.EDWSectionCode = lo.LineOfBusinessCode )
						AND map.EDWSectionCode IS NOT NULL	;

		INSERT  INTO  EDW_Staging.premium_sg.lineofbusiness
				( LineOfBusinessCode ,
				  LineOfBusinessName
				)
				SELECT DISTINCT
						map.EDWSectionCode AS class ,
						LTRIM(RTRIM(LOB.poldes)) AS clsdes
				FROM    AW_SRC.premium_singapore.xmm031 LOB
						LEFT JOIN DM_DataStandard.premium.MAP_PREMIUM_LOB map ON map.SectionCode = lob.poltyp AND map.Source_key = 5
				WHERE   1 = 1
						AND NOT EXISTS ( SELECT LineOfBusinessCode
										 FROM   EDW_Staging.premium_sg.lineofbusiness lo
										 WHERE  map.EDWSectionCode = lo.LineOfBusinessCode )
						AND map.EDWSectionCode IS NOT NULL	;


		--Labuan 

		INSERT  INTO  EDW_Staging.premium_sg.lineofbusiness
				( LineOfBusinessCode ,
				  LineOfBusinessName
				)
			SELECT DISTINCT
						map.EDWSectionCode AS class ,
						LTRIM(RTRIM(LOB.clsdes)) AS clsdes
				FROM    AW_SRC.premium_labuan.xmm016 LOB
						LEFT JOIN DM_DataStandard.premium.MAP_PREMIUM_LOB map ON map.SectionCode = lob.class AND map.Source_key = 6
				WHERE   1 = 1
						AND NOT EXISTS ( SELECT LineOfBusinessCode
										 FROM   EDW_Staging.premium_sg.lineofbusiness lo
										 WHERE  map.EDWSectionCode = lo.LineOfBusinessCode )
						AND map.EDWSectionCode IS NOT NULL	;

		INSERT  INTO  EDW_Staging.premium_sg.lineofbusiness
				( LineOfBusinessCode ,
				  LineOfBusinessName
				)
				SELECT DISTINCT
						map.EDWSectionCode AS class ,
						LTRIM(RTRIM(LOB.poldes)) AS clsdes
				FROM    AW_SRC.premium_labuan.xmm031 LOB
						LEFT JOIN DM_DataStandard.premium.MAP_PREMIUM_LOB map ON map.SectionCode = lob.poltyp AND map.Source_key = 6
				WHERE   1 = 1
						AND NOT EXISTS ( SELECT LineOfBusinessCode
										 FROM   EDW_Staging.premium_sg.lineofbusiness lo
										 WHERE  map.EDWSectionCode = lo.LineOfBusinessCode )
						AND map.EDWSectionCode IS NOT NULL	;

		-- Hong Kong 

		INSERT  INTO  EDW_Staging.premium_sg.lineofbusiness
				( LineOfBusinessCode ,
				  LineOfBusinessName
				)
			SELECT DISTINCT
						map.EDWSectionCode AS class ,
						LTRIM(RTRIM(LOB.clsdes)) AS clsdes
				FROM    AW_SRC.premium_hongkong.xmm016 LOB
						LEFT JOIN DM_DataStandard.premium.MAP_PREMIUM_LOB map ON map.SectionCode = lob.class AND map.Source_key = 7
				WHERE   1 = 1
						AND NOT EXISTS ( SELECT LineOfBusinessCode
										 FROM   EDW_Staging.premium_sg.lineofbusiness lo
										 WHERE  map.EDWSectionCode = lo.LineOfBusinessCode )
						AND map.EDWSectionCode IS NOT NULL	;

		INSERT  INTO  EDW_Staging.premium_sg.lineofbusiness
				( LineOfBusinessCode ,
				  LineOfBusinessName
				)
				SELECT DISTINCT
						map.EDWSectionCode AS class ,
						LTRIM(RTRIM(LOB.poldes)) AS clsdes
				FROM    AW_SRC.premium_hongkong.xmm031 LOB
						LEFT JOIN DM_DataStandard.premium.MAP_PREMIUM_LOB map ON map.SectionCode = lob.poltyp AND map.Source_key = 7
				WHERE   1 = 1
						AND NOT EXISTS ( SELECT LineOfBusinessCode
										 FROM   EDW_Staging.premium_sg.lineofbusiness lo
										 WHERE  map.EDWSectionCode = lo.LineOfBusinessCode )
						AND map.EDWSectionCode IS NOT NULL	;

			-- Add mapping for novation pre-acq data, HK mortgage insurance (GOLD-84)
			IF NOT EXISTS (SELECT * FROM premium_sg.lineofbusiness lo WHERE lo.LineOfBusinessCode = 'MMI_ARCH_HK')
			BEGIN 
				INSERT  INTO  EDW_Staging.premium_sg.lineofbusiness
					( LineOfBusinessCode ,
					  LineOfBusinessName
					)
					SELECT 'MMI_ARCH_HK',
							'HK Standard Mortgage - Arch' 
			END 

			UPDATE premium_sg.lineofbusiness 
			SET LineOfBusinessName = 'HK Standard Mortgage - AWAC'
			WHERE LineOfBusinessCode = 'MMI_HK'

		---Singapore 

		INSERT  INTO EDW_Staging.premium_sg.transactionlineofbusiness
				( LineOfBusinessCode ,
				  LineOfBusinessName
				)
				SELECT DISTINCT
						map.EDWSectionCode AS class ,
						LTRIM(RTRIM(LOB.clsdes)) AS clsdes
				FROM    AW_SRC.premium_singapore.xmm016 LOB
						LEFT JOIN DM_DataStandard.premium.MAP_PREMIUM_LOB map ON map.SectionCode = lob.class AND map.Source_key = 5
				WHERE   1 = 1
						AND NOT EXISTS ( SELECT LineOfBusinessCode
										 FROM   EDW_Staging.premium_sg.transactionlineofbusiness lo
										 WHERE  map.EDWSectionCode = lo.LineOfBusinessCode )
						AND map.EDWSectionCode IS NOT NULL	;


		INSERT  INTO EDW_Staging.premium_sg.transactionlineofbusiness
				( LineOfBusinessCode ,
				  LineOfBusinessName
				)
				SELECT DISTINCT
						map.EDWSectionCode AS class ,
						LTRIM(RTRIM(LOB.poldes)) AS clsdes
				FROM    AW_SRC.premium_singapore.xmm031 LOB
						LEFT JOIN DM_DataStandard.premium.MAP_PREMIUM_LOB map ON map.SectionCode = lob.poltyp AND map.Source_key = 5
				WHERE   1 = 1
						AND NOT EXISTS ( SELECT LineOfBusinessCode
										 FROM   EDW_Staging.premium_sg.transactionlineofbusiness lo
										 WHERE  map.EDWSectionCode = lo.LineOfBusinessCode )
						AND map.EDWSectionCode IS NOT NULL	;


		----Labuan 

		INSERT  INTO EDW_Staging.premium_sg.transactionlineofbusiness
				( LineOfBusinessCode ,
				  LineOfBusinessName
				)
		   SELECT DISTINCT
						map.EDWSectionCode AS class ,
						LTRIM(RTRIM(LOB.clsdes)) AS clsdes
				FROM    AW_SRC.premium_labuan.xmm016 LOB
						LEFT JOIN DM_DataStandard.premium.MAP_PREMIUM_LOB map ON map.SectionCode = lob.class AND map.Source_key = 6
				WHERE   1 = 1
						AND NOT EXISTS ( SELECT LineOfBusinessCode
										 FROM   EDW_Staging.premium_sg.transactionlineofbusiness lo
										 WHERE  map.EDWSectionCode = lo.LineOfBusinessCode )
						AND map.EDWSectionCode IS NOT NULL	;


		INSERT  INTO EDW_Staging.premium_sg.transactionlineofbusiness
				( LineOfBusinessCode ,
				  LineOfBusinessName
				)
				SELECT DISTINCT
						map.EDWSectionCode AS class ,
						LTRIM(RTRIM(LOB.poldes)) AS clsdes
				FROM    AW_SRC.premium_labuan.xmm031 LOB
						LEFT JOIN DM_DataStandard.premium.MAP_PREMIUM_LOB map ON map.SectionCode = lob.poltyp AND map.Source_key = 6
				WHERE   1 = 1
						AND NOT EXISTS ( SELECT LineOfBusinessCode
										 FROM   EDW_Staging.premium_sg.transactionlineofbusiness lo
										 WHERE  map.EDWSectionCode = lo.LineOfBusinessCode )
						AND map.EDWSectionCode IS NOT NULL	;


		--Hong Kong 
		INSERT  INTO EDW_Staging.premium_sg.transactionlineofbusiness
				( LineOfBusinessCode ,
				  LineOfBusinessName
				)

		   SELECT DISTINCT
						map.EDWSectionCode AS class ,
						LTRIM(RTRIM(LOB.clsdes)) AS clsdes
				FROM    AW_SRC.premium_hongkong.xmm016 LOB
						LEFT JOIN DM_DataStandard.premium.MAP_PREMIUM_LOB map ON map.SectionCode = lob.class AND map.Source_key = 7
				WHERE   1 = 1
						AND NOT EXISTS ( SELECT LineOfBusinessCode
										 FROM   EDW_Staging.premium_sg.transactionlineofbusiness lo
										 WHERE  map.EDWSectionCode = lo.LineOfBusinessCode )
						AND map.EDWSectionCode IS NOT NULL	;
	
	
		INSERT  INTO EDW_Staging.premium_sg.transactionlineofbusiness
				( LineOfBusinessCode ,
				  LineOfBusinessName
				)
				SELECT DISTINCT
						map.EDWSectionCode AS class ,
						LTRIM(RTRIM(LOB.poldes)) AS clsdes
				FROM    AW_SRC.premium_hongkong.xmm031 LOB
						LEFT JOIN DM_DataStandard.premium.MAP_PREMIUM_LOB map ON map.SectionCode = lob.poltyp AND map.Source_key = 7
				WHERE   1 = 1
						AND NOT EXISTS ( SELECT LineOfBusinessCode
										 FROM   EDW_Staging.premium_sg.transactionlineofbusiness lo
										 WHERE  map.EDWSectionCode = lo.LineOfBusinessCode )
						AND map.EDWSectionCode IS NOT NULL	;

		------ Insert  EMBCE , EMBCRE , EMBSCE into STG_CBE_LineofBusiness---- 

		IF NOT EXISTS (SELECT LineOfBusinessCode FROM  EDW_Staging.premium_sg.lineofbusiness WHERE lineofbusinesscode = 	'EMBCE')
		INSERT INTO EDW_Staging.premium_sg.lineofbusiness VALUES ( 'EMBCE' , 'MACHINERY BREAKDOWN')
		IF NOT EXISTS (SELECT LineOfBusinessCode FROM  EDW_Staging.premium_sg.lineofbusiness WHERE lineofbusinesscode = 	'EMBRCE')
		INSERT INTO EDW_Staging.premium_sg.lineofbusiness VALUES ( 'EMBRCE' , 'MACHINERY BREAKDOWN')
		IF NOT EXISTS (SELECT LineOfBusinessCode FROM  EDW_Staging.premium_sg.lineofbusiness WHERE lineofbusinesscode = 	'EMBSCE')
		INSERT INTO EDW_Staging.premium_sg.lineofbusiness VALUES ( 'EMBSCE', 'MACHINERY BREAKDOWN')

		-------Insert  EMBCE , EMBCRE , EMBSCE into STG_CBE_TransactionLineofBusiness---
		IF NOT EXISTS (SELECT LineOfBusinessCode FROM  EDW_Staging.premium_sg.transactionlineofbusiness WHERE lineofbusinesscode = 	'EMBCE')
		INSERT INTO EDW_Staging.premium_sg.transactionlineofbusiness VALUES ( 'EMBCE' , 'MACHINERY BREAKDOWN')
		IF NOT EXISTS (SELECT LineOfBusinessCode FROM  EDW_Staging.premium_sg.transactionlineofbusiness WHERE lineofbusinesscode = 	'EMBRCE')
		INSERT INTO EDW_Staging.premium_sg.transactionlineofbusiness VALUES ( 'EMBRCE' , 'MACHINERY BREAKDOWN')
		IF NOT EXISTS (SELECT LineOfBusinessCode FROM  EDW_Staging.premium_sg.transactionlineofbusiness WHERE lineofbusinesscode = 	'EMBSCE')
		INSERT INTO EDW_Staging.premium_sg.transactionlineofbusiness VALUES ( 'EMBSCE', 'MACHINERY BREAKDOWN')
	
			-- Add mapping for novation pre-acq data, HK mortgage insurance (GOLD-84)
			IF NOT EXISTS (SELECT * FROM premium_sg.transactionlineofbusiness lo WHERE lo.LineOfBusinessCode = 'MMI_ARCH_HK')
			BEGIN 
				INSERT  INTO  EDW_Staging.premium_sg.transactionlineofbusiness
					( LineOfBusinessCode ,
					  LineOfBusinessName
					)
					SELECT 'MMI_ARCH_HK',
							'HK Standard Mortgage - Arch' 
			END 

			UPDATE premium_sg.transactionlineofbusiness
			SET LineOfBusinessName = 'HK Standard Mortgage - AWAC'
			WHERE LineOfBusinessCode = 'MMI_HK'

		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                         @vn_max_event_id)
                                         
		SELECT @vdt_data_datetime = (SELECT sql_date FROM etl.dbo.DAY WHERE today = 1)    

		/*Update etl_controller:*/
                       
		EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
           @pn_rows_processed = @vn_rows_processed,
           @pdt_data_datetime = @vdt_data_datetime,
           @pdt_process_start_datetime = @vdt_process_start_datetime,
           @pdt_process_end_datetime = @vdt_process_end_datetime,
           @pn_error_number = @vn_error, @ps_comment = NULL,
           @pn_max_processed_event_id = @vn_max_event_id						
						
        COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0 
            BEGIN
                ROLLBACK TRANSACTION ;
            END

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

        SET @vs_user_message = 'Error: Loading table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.'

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

        SET @vs_user_message = ERROR_MESSAGE() ;
        SET @vn_error_severity = ERROR_SEVERITY() ;
        SET @vn_error_state = ERROR_STATE() ;

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH	


