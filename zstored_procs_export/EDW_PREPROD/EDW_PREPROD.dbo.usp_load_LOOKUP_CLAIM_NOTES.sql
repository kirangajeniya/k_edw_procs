-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_CLAIM_NOTES

     -- EXEC usp_load_LOOKUP_CLAIM_NOTES
CREATE PROCEDURE [dbo].[usp_load_LOOKUP_CLAIM_NOTES]
AS /*****************************************************************************
	**		Name:	dbo.usp_load_LOOKUP_CLAIM_NOTES
	**		Desc:	This proc loads data into
	**          EDW_PREPROD.dbo.LOOKUP_CLAIM_NOTES.
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		04/09/2017	Russell Ines		Create lookup for claim notes
	******************************************************************************/
	
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED
	
    SET NOCOUNT ON
   -- SET ANSI_WARNINGS OFF 
	
    DECLARE  
		@ContractCertainty_data_datetime DATETIME ,
		@vs_process_name VARCHAR(100) ,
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
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION

		TRUNCATE TABLE [dbo].[LOOKUP_CLAIM_NOTES]

		;WITH notes
		AS
		(
			SELECT 
				[clm].[FAFAMR] AS ClaimReference,
				FAFATL AS claimTitle,
				LTRIM(RTRIM(LEFT(narr.NRNRNR, 4))) AS [Code], 
				LTRIM(RTRIM(RIGHT(narr.NRNRNR, 70))) AS SingleNote,
				[narr].[NRNRSQ] AS SequenceNumber,
				CASE WHEN LTRIM(RTRIM(LEFT(narr.NRNRNR, 4))) = '0000' THEN 'Claim Title Extension' ELSE ISNULL([descs].[CVV235],'') END AS  Description
			FROM SRC_GENIUS_DB.dbo.[ZKFADF00_ClaimMaster] clm 
			JOIN [SRC_GENIUS_DB].dbo.ZNNRDF00_NarrativeLine narr ON clm.fafang = narr.NRNRGU
			LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZHCVDF00 descs ON LTRIM(RTRIM(LEFT(narr.NRNRNR, 4))) = descs.CVV243 AND CVVG01 = 'EF'
			WHERE
			(LTRIM(RTRIM(LEFT(narr.NRNRNR, 4)))) BETWEEN '0000' AND '9999'
			AND NOT LTRIM(RTRIM(RIGHT(narr.NRNRNR, 70))) LIKE '%' +CHAR(7) + '%' --CDA
		)
		INSERT INTO [dbo].[LOOKUP_CLAIM_NOTES]
		(
			[CLM_SECT_OID],
			[Code], 
			[Description], 
			[Note]
		)
		SELECT DISTINCT 
			[clm].[BE_ID] AS CLM_SECT_OID, 
			a.[Code] COLLATE DATABASE_DEFAULT, 
			a.[Description] COLLATE DATABASE_DEFAULT,
			CONVERT(VARCHAR(4000),
				LEFT(
					(
						SELECT SingleNote +' ' AS [text()]
						FROM notes b
						WHERE a.ClaimReference = b.ClaimReference
						AND a.[Code] = b.[Code]
						AND a.[Description] = b.[Description]
						ORDER BY SequenceNumber
						FOR XML PATH(''),TYPE).value('.','VARCHAR(MAX)'
					)
					,4000
				)
			) COLLATE DATABASE_DEFAULT AS Note
		FROM [notes] a JOIN [dbo].[MAP_CLM_EDW] clm
			ON a.[ClaimReference] COLLATE DATABASE_DEFAULT = clm.[CLM_MSTR_REF]




		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                          @vn_max_event_id)
                                         
        SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                       FROM     ETL.dbo.day
                                       WHERE    today = 1
                                     )    

		/*Update etl_controller:*/
                       
        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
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
                ROLLBACK TRANSACTION;
            END

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

        SET @vs_user_message = 'Error: Loading destination_table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id
            
		/*Log error in error_log table */

        EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH	


