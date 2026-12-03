-- Database: EDW_PREPROD
-- Schema: cognos
-- Procedure: usp_load_audit_numbers_claims


CREATE PROCEDURE cognos.usp_load_audit_numbers_claims (@source_key INT)
AS
    SET NOCOUNT ON;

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

    SET @vn_error = 0;
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID);
    SET @vn_rows_processed = 0;
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

    BEGIN TRY

        BEGIN TRANSACTION;

        IF @source_key IN ( 5, 6 )
        BEGIN


            INSERT INTO EDW_PREPROD.cognos.audit_numbers
            (
                source_key,
                hash_byte_audit_number,
                datetime_inserted,
                fact_type,
                concatenated_source_value
            )
            SELECT TDS.source_key,
                TDS.hash_byte_audit_number AS hash_byte_audit_number,
                GETDATE() AS datetime_inserted,
                'claim',
                TDS.concatenated_audit_string
            FROM EDW_Staging..STG_CLM_TDS_Claims_premium TDS
                LEFT OUTER JOIN EDW_PREPROD.cognos.audit_numbers ADT
                    ON TDS.source_key = ADT.source_key
                       AND TDS.hash_byte_audit_number = ADT.hash_byte_audit_number
                       AND ADT.fact_type = 'claim'
            WHERE TDS.source_key = @source_key
                  AND ADT.hash_byte_audit_number IS NULL;


            SET @vn_rows_processed = @@ROWCOUNT;

            UPDATE t
            SET audit_number = s.edw_audit_number,
                edw_audit_number = s.edw_audit_number
            FROM EDW_Staging..STG_CLM_TDS_Claims_premium t
                JOIN EDW_PREPROD.cognos.audit_numbers s
                    ON s.source_key = t.source_key
                       AND t.hash_byte_audit_number = s.hash_byte_audit_number
            WHERE s.source_key = @source_key
                  AND s.fact_type = 'claim';


				     INSERT INTO EDW_PREPROD.cognos.audit_numbers
            (
                source_key,
                hash_byte_audit_number,
                datetime_inserted,
                fact_type,
                concatenated_source_value
            )
            SELECT TDS.source_key,
                TDS.hash_byte_audit_number AS hash_byte_audit_number,
                GETDATE() AS datetime_inserted,
                'claim',
                TDS.concatenated_audit_string
            FROM EDW_Staging.premium_sg.tds_claims TDS
                LEFT OUTER JOIN EDW_PREPROD.cognos.audit_numbers ADT
                    ON TDS.source_key = ADT.source_key
                       AND TDS.hash_byte_audit_number = ADT.hash_byte_audit_number
                       AND ADT.fact_type = 'claim'
            WHERE TDS.source_key = @source_key
                  AND ADT.hash_byte_audit_number IS NULL;

			 UPDATE t
            SET audit_number = s.edw_audit_number,
                edw_audit_number = s.edw_audit_number
            FROM EDW_Staging.premium_sg.tds_claims t
                JOIN EDW_PREPROD.cognos.audit_numbers s
                    ON s.source_key = t.source_key
                       AND t.hash_byte_audit_number = s.hash_byte_audit_number
            WHERE s.source_key = @source_key
                  AND s.fact_type = 'claim';
        END;

		IF @source_key IN ( 7 )
        BEGIN
			/**********************************************************************************
			Due to performance reasons this block is handled differently
			**********************************************************************************/
			IF OBJECT_ID('tempdb.dbo.#new_tds_claims_audit_numbers') IS NOT NULL
			DROP TABLE #new_tds_claims_audit_numbers;

			SELECT	TDS.source_key,
					TDS.hash_byte_audit_number AS hash_byte_audit_number,
					GETDATE() AS datetime_inserted,
					'claim' AS fact_type,
					CAST(TDS.concatenated_audit_string AS VARCHAR(500)) AS concatenated_source_value
			INTO	#new_tds_claims_audit_numbers
			FROM	EDW_Staging.premium_hk.tds_claims AS TDS WITH(NOLOCK)
			WHERE	NOT EXISTS 
					(SELECT 1 FROM EDW_PREPROD.cognos.audit_numbers AS an WITH(NOLOCK) WHERE an.source_key = 7 AND an.fact_type = 'claim' AND an.hash_byte_audit_number = TDS.hash_byte_audit_number);

            INSERT INTO EDW_PREPROD.cognos.audit_numbers
				(   source_key,
					hash_byte_audit_number,
					datetime_inserted,
					fact_type,
					concatenated_source_value
				)
            SELECT	source_key,
					hash_byte_audit_number,
					datetime_inserted,
					fact_type,
					concatenated_source_value 
			FROM #new_tds_claims_audit_numbers;

            SET @vn_rows_processed = @@ROWCOUNT;

            UPDATE  t
            SET     audit_number = s.edw_audit_number ,
                    edw_audit_number = s.edw_audit_number
            FROM    EDW_Staging.premium_hk.tds_claims AS t
                    JOIN EDW_PREPROD.cognos.audit_numbers s ON s.source_key = t.source_key
                                                              AND t.hash_byte_audit_number = s.hash_byte_audit_number
            WHERE   s.source_key = @source_key
                    AND s.fact_type = 'claim';

            SET @vn_rows_processed = @@ROWCOUNT;

        END;


        IF @source_key IN ( 9,10 )
        BEGIN

            INSERT INTO EDW_PREPROD.cognos.audit_numbers
				(
					source_key,
					hash_byte_audit_number,
					datetime_inserted,
					fact_type,
					concatenated_source_value
				)
            SELECT  TDS.source_key ,
                    TDS.hash_byte_audit_number AS hash_byte_audit_number ,
                    GETDATE() AS datetime_inserted ,
                    'claim' ,
                    TDS.concatenated_audit_string AS concatenated_source_value
            FROM    EDW_Staging.FGEN.TDS_Claims TDS
                    LEFT OUTER JOIN EDW_PREPROD.cognos.audit_numbers ADT ON TDS.source_key = ADT.source_key
                                                              AND TDS.hash_byte_audit_number = ADT.hash_byte_audit_number
                                                              AND ADT.fact_type = 'claim'
            WHERE   TDS.source_key = @source_key
                    AND ADT.hash_byte_audit_number IS NULL;


            SET @vn_rows_processed = @@ROWCOUNT;

            UPDATE  t
            SET     audit_number = s.edw_audit_number ,
                    edw_audit_number = s.edw_audit_number
            FROM    EDW_Staging.FGEN.TDS_Claims t
                    JOIN EDW_PREPROD.cognos.audit_numbers s ON s.source_key = t.source_key
                                                              AND t.hash_byte_audit_number = s.hash_byte_audit_number
            WHERE   s.source_key = @source_key
                    AND s.fact_type = 'claim';

			--Santosh - 27/April/2017 - update additional tds_claims table..
            UPDATE  t
            SET     audit_number = s.edw_audit_number ,
                    edw_audit_number = s.edw_audit_number
            FROM    EDW_Staging.FGEN.additional_tds_claims_fields t
                    JOIN EDW_PREPROD.cognos.audit_numbers s ON s.source_key = t.source_key
                                                              AND t.hash_byte_audit_number = s.hash_byte_audit_number
            WHERE   s.source_key = @source_key
                    AND s.fact_type = 'claim';


            SET @vn_rows_processed = @@ROWCOUNT;

        END;

        --WEBSURE
        IF @source_key IN ( 11 )
        BEGIN

            INSERT INTO EDW_PREPROD.cognos.audit_numbers
				(
					source_key,
					hash_byte_audit_number,
					datetime_inserted,
					fact_type,
					concatenated_source_value
				)
            SELECT  TDS.source_key ,
                    TDS.hash_byte_audit_number AS hash_byte_audit_number ,
                    GETDATE() AS datetime_inserted ,
                    'claim' ,
                    TDS.concatenated_audit_string AS concatenated_source_value
            FROM    EDW_Staging.websure.TDS_Claims TDS
                    LEFT OUTER JOIN EDW_PREPROD.cognos.audit_numbers ADT ON TDS.source_key = ADT.source_key
                                                              AND TDS.hash_byte_audit_number = ADT.hash_byte_audit_number
                                                              AND ADT.fact_type = 'claim'
            WHERE   TDS.source_key = @source_key
                    AND ADT.hash_byte_audit_number IS NULL;


            SET @vn_rows_processed = @@ROWCOUNT;

            UPDATE  t
            SET     audit_number = s.edw_audit_number ,
                    edw_audit_number = s.edw_audit_number
            FROM    EDW_Staging.websure.TDS_Claims t
                    JOIN EDW_PREPROD.cognos.audit_numbers s ON s.source_key = t.source_key
                                                              AND t.hash_byte_audit_number = s.hash_byte_audit_number
            WHERE   s.source_key = @source_key
                    AND s.fact_type = 'claim';

            SET @vn_rows_processed = @@ROWCOUNT;

        END;
		--STEADFAST
		 IF @source_key IN ( 13 )
        BEGIN

            INSERT INTO EDW_PREPROD.cognos.audit_numbers
				(
					source_key,
					hash_byte_audit_number,
					datetime_inserted,
					fact_type,
					concatenated_source_value
				)
            SELECT  TDS.source_key ,
                    TDS.hash_byte_audit_number AS hash_byte_audit_number ,
                    GETDATE() AS datetime_inserted ,
                    'claim' ,
                    TDS.concatenated_audit_string AS concatenated_source_value
            FROM    AW_STG.steadfast.tds_claims AS TDS
                    LEFT OUTER JOIN EDW_PREPROD.cognos.audit_numbers ADT ON TDS.source_key = ADT.source_key
                                                              AND TDS.hash_byte_audit_number = ADT.hash_byte_audit_number
                                                              AND ADT.fact_type = 'claim'
            WHERE   TDS.source_key = @source_key
                    AND ADT.hash_byte_audit_number IS NULL;


            SET @vn_rows_processed = @@ROWCOUNT;

            UPDATE  t
            SET     audit_number = s.edw_audit_number ,
                    edw_audit_number = s.edw_audit_number
            FROM    AW_STG.steadfast.tds_claims AS t
                    JOIN EDW_PREPROD.cognos.audit_numbers s ON s.source_key = t.source_key
                                                              AND t.hash_byte_audit_number = s.hash_byte_audit_number
            WHERE   s.source_key = @source_key
                    AND s.fact_type = 'claim';

            SET @vn_rows_processed = @@ROWCOUNT;

        END;

				--GENIUS
		 IF @source_key IN ( 2 )
        BEGIN

            INSERT INTO EDW_PREPROD.cognos.audit_numbers
				(
					source_key,
					hash_byte_audit_number,
					datetime_inserted,
					fact_type,
					concatenated_source_value
				)
            SELECT  2 AS source_key ,
                    TDS.hash_byte_audit_number AS hash_byte_audit_number ,
                    GETDATE() AS datetime_inserted ,
                    'claim' ,
                    TDS.concatenated_audit_string AS concatenated_source_value
            FROM    EDW_Staging.Genius.tds_claims AS TDS
                    LEFT OUTER JOIN EDW_PREPROD.cognos.audit_numbers ADT 
						ON TDS.hash_byte_audit_number = ADT.hash_byte_audit_number
                        AND ADT.fact_type = 'claim'
            WHERE   --ADT.source_key = @source_key  					AND 
				ADT.hash_byte_audit_number IS NULL;


            SET @vn_rows_processed = @@ROWCOUNT;

            UPDATE  t
            SET     audit_number = s.edw_audit_number ,
                    edw_audit_number = s.edw_audit_number
            FROM    EDW_Staging.Genius.tds_claims AS t
                    JOIN EDW_PREPROD.cognos.audit_numbers s 
						ON  t.hash_byte_audit_number = s.hash_byte_audit_number
            WHERE   s.source_key = @source_key
                    AND s.fact_type = 'claim';

            SET @vn_rows_processed = @@ROWCOUNT;

        END;

				--DRAGON
		 IF @source_key IN ( 3 )
        BEGIN

            INSERT INTO EDW_PREPROD.cognos.audit_numbers
				(
					source_key,
					hash_byte_audit_number,
					datetime_inserted,
					fact_type,
					concatenated_source_value
				)
            SELECT  3 AS source_key ,
                    TDS.hash_byte_audit_number AS hash_byte_audit_number ,
                    GETDATE() AS datetime_inserted ,
                    'claim' ,
                    TDS.concatenated_audit_string AS concatenated_source_value
            FROM    EDW_Staging.Dragon.tds_claims AS TDS
                    LEFT OUTER JOIN EDW_PREPROD.cognos.audit_numbers ADT 
						ON TDS.hash_byte_audit_number = ADT.hash_byte_audit_number
                        AND ADT.fact_type = 'claim'
            WHERE   --ADT.source_key = @source_key  					AND 
				ADT.hash_byte_audit_number IS NULL;


            SET @vn_rows_processed = @@ROWCOUNT;

            UPDATE  t
            SET     audit_number = s.edw_audit_number ,
                    edw_audit_number = s.edw_audit_number
            FROM    EDW_Staging.Dragon.tds_claims AS t
                    JOIN EDW_PREPROD.cognos.audit_numbers s 
						ON  t.hash_byte_audit_number = s.hash_byte_audit_number
            WHERE   s.source_key = @source_key
                    AND s.fact_type = 'claim';

            SET @vn_rows_processed = @@ROWCOUNT;

        END;

				--EBAO
		 IF @source_key IN ( 17 )
        BEGIN

            INSERT INTO EDW_PREPROD.cognos.audit_numbers
				(
					source_key,
					hash_byte_audit_number,
					datetime_inserted,
					fact_type,
					concatenated_source_value
				)
            SELECT  17 AS source_key ,
                    TDS.hash_byte_audit_number AS hash_byte_audit_number ,
                    GETDATE() AS datetime_inserted ,
                    'claim' ,
                    TDS.concatenated_audit_string AS concatenated_source_value
            FROM    EDW_Staging.eBao.TdsClaims AS TDS
                    LEFT OUTER JOIN EDW_PREPROD.cognos.audit_numbers ADT 
						ON TDS.hash_byte_audit_number = ADT.hash_byte_audit_number
                        AND ADT.fact_type = 'claim'
            WHERE   --ADT.source_key = @source_key  					AND 
				ADT.hash_byte_audit_number IS NULL;


            SET @vn_rows_processed = @@ROWCOUNT;

            UPDATE  t
            SET     audit_number = s.edw_audit_number ,
                    edw_audit_number = s.edw_audit_number
            FROM    EDW_Staging.eBao.TdsClaims AS t
                    JOIN EDW_PREPROD.cognos.audit_numbers s 
						ON  t.hash_byte_audit_number = s.hash_byte_audit_number
            WHERE   s.source_key = @source_key
                    AND s.fact_type = 'claim';

            SET @vn_rows_processed = @@ROWCOUNT;

        END;

        IF @source_key IN ( 18 )
        BEGIN
						   
		INSERT INTO EDW_PREPROD.cognos.audit_numbers
            (
                source_key,
                hash_byte_audit_number,
                datetime_inserted,
                fact_type,
                concatenated_source_value
            )
            SELECT TDS.source_key,
                TDS.hash_byte_audit_number AS hash_byte_audit_number,
                GETDATE() AS datetime_inserted,
                'claim',
                TDS.concatenated_audit_string
            FROM EDW_Staging.premium_au.tds_claims TDS
                LEFT OUTER JOIN EDW_PREPROD.cognos.audit_numbers ADT
                    ON TDS.source_key = ADT.source_key
                       AND TDS.hash_byte_audit_number = ADT.hash_byte_audit_number
                       AND ADT.fact_type = 'claim'
            WHERE TDS.source_key = @source_key
                  AND ADT.hash_byte_audit_number IS NULL;

			 UPDATE t
            SET audit_number = s.edw_audit_number,
                edw_audit_number = s.edw_audit_number
            FROM EDW_Staging.premium_au.tds_claims t
                JOIN EDW_PREPROD.cognos.audit_numbers s
                    ON s.source_key = t.source_key
                       AND t.hash_byte_audit_number = s.hash_byte_audit_number
            WHERE s.source_key = @source_key
                  AND s.fact_type = 'claim';
        END;

		IF @source_key	= 1  
		BEGIN

			INSERT INTO EDW_PREPROD.cognos.audit_numbers	(
				source_key,
				hash_byte_audit_number,
				datetime_inserted,
				fact_type,
				concatenated_source_value
			)
			SELECT
				source_key					= TDS.source_key,
				TDS.hash_byte_audit_number,
				datetime_inserted			= GETDATE(),
				fact_type					= 'claim',
				concatenated_source_value	= TDS.concatenated_audit_string
			FROM
							EDW_Staging.openbox.TDS_Claims		TDS
				LEFT JOIN	EDW_PREPROD.cognos.audit_numbers	ADT 
					ON		TDS.hash_byte_audit_number	= ADT.hash_byte_audit_number
						AND	ADT.fact_type				= 'claim'
			WHERE
				ADT.hash_byte_audit_number	IS NULL;

			SET @vn_rows_processed = @@ROWCOUNT;

			UPDATE	TDS
			SET
			--	audit_number		= ADT.edw_audit_number,		--do not enforce EDW2 value, in favor of using source_system's generated custom values
				edw_audit_number	= ADT.edw_audit_number
			FROM
						EDW_Staging.openbox.TDS_Claims		TDS
				JOIN	EDW_PREPROD.cognos.audit_numbers	ADT 
					ON	TDS.hash_byte_audit_number	= ADT.hash_byte_audit_number
			WHERE
					ADT.source_key	= @source_key
				AND	ADT.fact_type	= 'claim';

			SET @vn_rows_processed = @@ROWCOUNT;

		END;

		--eBao NA

		 IF @source_key IN ( 19 )
        BEGIN

            INSERT INTO EDW_PREPROD.cognos.audit_numbers
				(
					source_key,
					hash_byte_audit_number,
					datetime_inserted,
					fact_type,
					concatenated_source_value
				)
            SELECT  19 AS source_key ,
                    TDS.hash_byte_audit_number AS hash_byte_audit_number ,
                    GETDATE() AS datetime_inserted ,
                    'claim' ,
                    TDS.concatenated_audit_string AS concatenated_source_value
            FROM    EDW_Staging.eBao_na.TdsClaims AS TDS
                    LEFT OUTER JOIN EDW_PREPROD.cognos.audit_numbers ADT 
						ON TDS.hash_byte_audit_number = ADT.hash_byte_audit_number
                        AND ADT.fact_type = 'claim'
            WHERE   --ADT.source_key = @source_key  					AND 
				ADT.hash_byte_audit_number IS NULL;


            SET @vn_rows_processed = @@ROWCOUNT;

            UPDATE  t
            SET     audit_number = s.edw_audit_number ,
                    edw_audit_number = s.edw_audit_number
            FROM    EDW_Staging.eBao_na.TdsClaims AS t
                    JOIN EDW_PREPROD.cognos.audit_numbers s 
						ON  t.hash_byte_audit_number = s.hash_byte_audit_number
            WHERE   s.source_key = @source_key
                    AND s.fact_type = 'claim';

            SET @vn_rows_processed = @@ROWCOUNT;

        END;

        /*Gather info for etl_controller*/

        SET @vn_last_processed_event_id = SCOPE_IDENTITY();
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
        SELECT @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                            @vn_max_event_id
                                        );

        SELECT @vdt_data_datetime =
        (
            SELECT sql_date FROM ETL.dbo.day WHERE today = 1
        );

        /*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error,
            @ps_comment = NULL,
            @pn_max_processed_event_id = @vn_max_event_id;

        COMMIT TRANSACTION;

    END TRY
    BEGIN CATCH

        IF @@TRANCOUNT > 0
        BEGIN
            ROLLBACK TRANSACTION;
        END;

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

        SET @vs_user_message
            = 'Error: Loading table_name between ' + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
              + CAST(@vn_max_event_id AS VARCHAR) + '.';

        /*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error,
            @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id;

        /*Log error in error_log table */

        EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name,
            @user_message = @vs_user_message,
            @status = 0,
            @remedy = 'Contact EDW team';

        /*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR(@vs_user_message, @vn_error_severity, @vn_error_state);

    END CATCH;

