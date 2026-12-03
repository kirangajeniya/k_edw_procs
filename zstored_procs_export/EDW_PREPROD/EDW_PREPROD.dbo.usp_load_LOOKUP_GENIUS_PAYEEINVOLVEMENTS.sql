-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_GENIUS_PAYEEINVOLVEMENTS


CREATE PROCEDURE dbo.usp_load_LOOKUP_GENIUS_PAYEEINVOLVEMENTS
AS

 /*****************************************************************************
	**		Name:	dbo.usp_load_LOOKUP_GENIUS_PAYEEINVOLVEMENTS
	**		Desc:	This proc loads data into
	**          EDW_PREPROD.dbo.LOOKUP_GENIUS_PAYEEINVOLVEMENTS.
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		03/06/2019	Tom Pickrell       Initial version.
	**      01/20/2024  Punna Reddy        SD-266644 - Combine GENIUS and WEBSURE source tables
	******************************************************************************/
	
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED
	
    SET NOCOUNT ON
   -- SET ANSI_WARNINGS OFF 
	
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
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION

-- set up indexes
        IF NOT EXISTS ( SELECT  name
                        FROM    SRC_GENIUS_DB.sys.sysindexes
                        WHERE   name = 'NCI_ZNNZ' )
            CREATE NONCLUSTERED INDEX NCI_ZNNZ
            ON SRC_GENIUS_DB.[dbo].[ZNNZDF00_NametoAddress] ([NZNACD],[NZADFG]);
        IF NOT EXISTS ( SELECT  name
                        FROM    SRC_GENIUS_DB.sys.sysindexes
                        WHERE   name = 'NCI_ZNN8' )
            CREATE NONCLUSTERED INDEX NCI_ZNN8
            ON SRC_GENIUS_DB.[dbo].[ZNN8DF00_AdditionalDetails] ([N8NUCD])
            INCLUDE ([N8AT01],[N8NACD],[N8NRGU]);
        IF NOT EXISTS ( SELECT  name
                        FROM    SRC_GENIUS_DB.sys.sysindexes
                        WHERE   name = 'NCI_ZNNU' )
            CREATE NONCLUSTERED INDEX NCI_ZNNU
            ON SRC_GENIUS_DB.[dbo].[ZNNUDF00_NameUsage] ([NUNUCD])
            INCLUDE ([NUNACD]);
        IF NOT EXISTS ( SELECT  name
                        FROM    SRC_GENIUS_DB.sys.sysindexes
                        WHERE   name = 'NCI_ZNAQ' )
            CREATE NONCLUSTERED INDEX NCI_ZNAQ
            ON SRC_GENIUS_DB.[dbo].[ZNAQDF00_AddressHeader] ([AQADCD])
            INCLUDE ([AQADLC]);

        TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_GENIUS_PAYEEINVOLVEMENTS;

        INSERT INTO EDW_PREPROD.dbo.LOOKUP_GENIUS_PAYEEINVOLVEMENTS
        SELECT  LTRIM(nme.NANACD) COLLATE Latin1_General_CI_AI AS NameCode ,
                LTRIM(nme.NANANM) AS Name ,
                CASE WHEN RTRIM(LTRIM(nme.NANAFG)) = '1' THEN 'Company'
                     ELSE 'Person'
                END AS Name_Type ,
                Address.AQADLC AS Address ,
                ( SELECT    LTRIM(SUBSTRING(narr.NRNRNR, 9, 67))
                  FROM      SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine narr
                  WHERE     nad.N8NRGU = narr.NRNRGU
                            AND SUBSTRING(narr.NRNRNR, 1, 8) = 'Account|'
                ) AS AccountNumber ,
                ( SELECT    LTRIM(SUBSTRING(narr.NRNRNR, 5, 71))
                  FROM      SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine narr
                  WHERE     nad.N8NRGU = narr.NRNRGU
                            AND SUBSTRING(narr.NRNRNR, 1, 4) = 'ABA|'
                ) AS ABANumber ,
                ( SELECT    LTRIM(SUBSTRING(narr.NRNRNR, 7, 69))
                  FROM      SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine narr
                  WHERE     nad.N8NRGU = narr.NRNRGU
                            AND SUBSTRING(narr.NRNRNR, 1, 6) = 'SWIFT|'
                ) AS SWIFTCode ,
                ISNULL(( SELECT LTRIM(SUBSTRING(narr.NRNRNR, 11, 65))
                         FROM   SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine narr
                         WHERE  nad.N8NRGU = narr.NRNRGU
                                AND SUBSTRING(narr.NRNRNR, 1, 10) = 'EnteredBy|'
                       ), '') AS EnteredBy ,
                CASE WHEN ( SELECT  LTRIM(SUBSTRING(narr.NRNRNR, 11, 65))
                            FROM    SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine narr
                            WHERE   nad.N8NRGU = narr.NRNRGU
                                    AND SUBSTRING(narr.NRNRNR, 1, 10) = 'EnteredOn|'
                          ) IS NULL
                          OR ( SELECT   LTRIM(SUBSTRING(narr.NRNRNR, 11, 65))
                               FROM     SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine narr
                               WHERE    nad.N8NRGU = narr.NRNRGU
                                        AND SUBSTRING(narr.NRNRNR, 1, 10) = 'EnteredOn|'
                             ) = '' THEN ''
                     ELSE ( SELECT  CONVERT(DATETIME, EDW_Staging.dbo.udfOconv(LTRIM(RTRIM(SUBSTRING(narr.NRNRNR,
                                                              11, 65)))))
                            FROM    SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine narr
                            WHERE   nad.N8NRGU = narr.NRNRGU
                                    AND SUBSTRING(narr.NRNRNR, 1, 10) = 'EnteredOn|'
                          )
                END AS DateEntered ,
                ISNULL(( SELECT LTRIM(SUBSTRING(narr.NRNRNR, 10, 66))
                         FROM   SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine narr
                         WHERE  nad.N8NRGU = narr.NRNRGU
                                AND SUBSTRING(narr.NRNRNR, 1, 9) = 'VettedBy|'
                       ), '') AS VettedBy ,
                CASE WHEN ( SELECT  LTRIM(SUBSTRING(narr.NRNRNR, 10, 66))
                            FROM    SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine narr
                            WHERE   nad.N8NRGU = narr.NRNRGU
                                    AND SUBSTRING(narr.NRNRNR, 1, 9) = 'VettedOn|'
                          ) IS NULL
                          OR ( SELECT   LTRIM(SUBSTRING(narr.NRNRNR, 10, 66))
                               FROM     SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine narr
                               WHERE    nad.N8NRGU = narr.NRNRGU
                                        AND SUBSTRING(narr.NRNRNR, 1, 9) = 'VettedOn|'
                             ) = '' THEN ''
                     ELSE ( SELECT  CONVERT(DATETIME, EDW_Staging.dbo.udfOconv(LTRIM(RTRIM(SUBSTRING(narr.NRNRNR,
                                                              10, 66)))))
                            FROM    SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine narr
                            WHERE   nad.N8NRGU = narr.NRNRGU
                                    AND SUBSTRING(narr.NRNRNR, 1, 9) = 'VettedOn|'
                          )
                END AS DateVetted ,
                nmeUsg.NUNUCD AS NameUsageCode ,
                'Bank Detail' AS NameUsage
        FROM    SRC_GENIUS_DB.dbo.ZNNUDF00_NameUsage nmeUsg
                INNER JOIN SRC_GENIUS_DB.dbo.ZNNADF00_Name nme ON nmeUsg.NUNACD = nme.NANACD
                LEFT JOIN SRC_GENIUS_DB.dbo.ZNNZDF00_NametoAddress nmeAdd ON nme.NANACD = nmeAdd.NZNACD
                                                              AND nmeAdd.NZADFG = '1'
                                                              AND nmeAdd.NZNASQ = ( SELECT
                                                              MAX(nmeAdd2.NZNASQ)
                                                              FROM
                                                              SRC_GENIUS_DB.dbo.ZNNZDF00_NametoAddress nmeAdd2
                                                              WHERE
                                                              nmeAdd.NZNACD = nmeAdd2.NZNACD
                                                              AND nmeAdd2.NZADFG = '1'
                                                              )
                LEFT JOIN SRC_GENIUS_DB.dbo.ZNAQDF00_AddressHeader Address ON nmeAdd.NZADCD = Address.AQADCD
                INNER JOIN SRC_GENIUS_DB.dbo.ZNN8DF00_AdditionalDetails nad ON nme.NANACD = nad.N8NACD
                                                              AND nmeUsg.NUNUCD = nad.N8NUCD
                                                              AND nad.N8AT01 = ( SELECT
                                                              MAX(nad2.N8AT01)
                                                              FROM
                                                              SRC_GENIUS_DB.dbo.ZNN8DF00_AdditionalDetails nad2
                                                              WHERE
                                                              nad.N8NACD = nad2.N8NACD
                                                              AND nad.N8NUCD = nad2.N8NUCD
                                                              )
        WHERE   nmeUsg.NUNUCD = 'BDL'
        ORDER BY nme.NANANM;

        
		/*SD-266644 - Combine GENIUS reporting layer table source and WEBSURE source table: [AW_STG].[websure].[tblAccount] into a new table : LOOKUP_NEW_PAYEES*/
		TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_NEW_PAYEES;

		   INSERT INTO EDW_PREPROD.dbo.LOOKUP_NEW_PAYEES
            (
			[Source] ,
			[NameCode],
			[Name],
			[Name_Type],
			[AccountNumber],
			[ABANumber],
			[SWIFTCode],			
			[Address],
			[EnteredBy],
			[DateEntered],
			[VettedBy],
			[DateVetted],
			[NameUsageCode],
			[NameUsage]
            )
         SELECT DISTINCT
           'Genius'          AS Source,
           G1.NameCode       AS NameCode,
           LEFT(G1.Name, 50) AS Payee,
           G1.Name_Type      AS Payment_Type,
           G1.AccountNumber  AS Account_Number,
           G1.ABANumber      AS ABA_Number,
           G1.SWIFTCode      AS Swift_Code,         
           G1.Address        AS Address,
           G1.EnteredBy      AS Entered_By,
           G1.DateEntered    AS DateEntered,
		   G1.VettedBy       AS Vetted_By,
           G1.DateVetted     AS DateVetted,
		   G1.NameUsageCode  AS NameUsageCode,
		   G1.NameUsage      AS NameUsage
    FROM
           EDW_PREPROD.dbo.LOOKUP_GENIUS_PAYEEINVOLVEMENTS AS G1
    UNION
    SELECT DISTINCT
           'Websure'                                      AS Source,
           AccountID COLLATE SQL_Latin1_General_CP1_CI_AS AS NameCode,
           LEFT(AccountName, 50)                          AS Payee,
           CASE IndividualOrCompany
               WHEN 'I'
                   THEN
                   'Person'
               WHEN 'C'
                   THEN
                   'Company'
               ELSE
                   IndividualOrCompany
           END                                            AS Payment_Type,
           BankAccNumber                                  AS Account_Number,
           BankABA                                        AS ABA_Number,
           BankSWIFT                                      AS Swift_Code,
		   CASE TRIM(ISNULL(Address1, ''))
               WHEN ''
                   THEN
                   ''
               ELSE
                   Address1
           END + CASE TRIM(ISNULL(Address2, ''))
                     WHEN ''
                         THEN
                         ''
                     ELSE
                         ', ' + Address2
                 END + CASE TRIM(ISNULL(Address3, ''))
                           WHEN ''
                               THEN
                               ''
                           ELSE
                               ', ' + Address3
                       END + CASE TRIM(ISNULL(Address4, ''))
                                 WHEN ''
                                     THEN
                                     ''
                                 ELSE
                                     ', ' + Address4
                             END + CASE TRIM(ISNULL(Postcode, ''))
                                       WHEN ''
                                           THEN
                                           ''
                                       ELSE
                                           ', ' + Postcode
                                   END                    AS Address,
           '('+UPPER(ExtraInfo11)+') '+tu.FullName        AS Entered_By,
		   LastAccountDetailsChangeDate                   AS DateEntered,
           '('+UPPER(ExtraInfo13)+') '+tu2.FullName       AS Vetted_By,
		   LastAccountDetailsChangeDate                   AS DateVetted,
		   'BDL'  AS NameUsageCode,
		   'Bank Detail'     AS NameUsage
    FROM
           AW_STG.websure.tblAccount AS ta
		   LEFT JOIN [AW_STG].[websure].[qryEDW_Users] tu
		   ON ta.ExtraInfo11 = tu.UserName
		   LEFT JOIN [AW_STG].[websure].[qryEDW_Users] tu2
		   ON ta.ExtraInfo13 = tu2.UserName
    WHERE
           ExtraInfo12 = 'Y';

		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                          @vn_max_event_id)
                                         
        SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                       FROM     etl.dbo.DAY
                                       WHERE    today = 1
                                     )    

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
                ROLLBACK TRANSACTION;
            END

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

        SET @vs_user_message = 'Error: Loading destination_table_name between '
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

        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH	

