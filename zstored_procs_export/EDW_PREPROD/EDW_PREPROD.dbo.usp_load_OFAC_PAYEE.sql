-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_OFAC_PAYEE


CREATE PROCEDURE dbo.usp_load_OFAC_PAYEE
AS /*****************************************************************************
	**		Name:	dbo.usp_load_OFAC_PAYEE
	**		Desc:	This proc loads data into
	**          EDW_PREPROD.dbo.OFAC_PAYEE.
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		01/28/2015	Robert Mc Gonigle  Initial version.
	**                                   Separated each table load out of
	**                                   EDW_Staging.SSIS.usp_STG_Lookup_Tables_Build_Others
	**                                   into individual stored procs in EDW_PREPROD.
	**                                   AccuRev 1210, INC0187529, CCB #4695.
	******************************************************************************/
	
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
	
    SET NOCOUNT ON;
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
        @vs_object_name VARCHAR(50);

    SET @vn_error = 0;
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID);
    SET @vn_rows_processed = 0;
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

    BEGIN TRY 

        BEGIN TRANSACTION;

		

        IF OBJECT_ID('tempdb..#ofac_payee_temp') IS NOT NULL
            DROP TABLE #ofac_payee_temp;



        SELECT  [CompanyLegalName] ,
                [CompanyCode] ,
                [AddressLine1] ,
                [AddressLine2] ,
                [AddressLine3] ,
                [AddressLine4] ,
                [AddressLine5] ,
                [City] ,
                [State] ,
                [Country] ,
                [ZipCode] ,
                [System] ,
                SUBSTRING(master.dbo.fn_varbintohexstr(HASHBYTES('SHA1',
                                                              ( CAST(ISNULL([CompanyLegalName],
                                                              0) AS VARCHAR(10))
                                                              + CAST(ISNULL([CompanyCode],
                                                              0) AS VARCHAR(10))
                                                              + CAST(ISNULL([AddressLine1],
                                                              0) AS VARCHAR(10))
                                                              + CAST(ISNULL([AddressLine2],
                                                              0) AS VARCHAR(10))
                                                              + CAST(ISNULL([AddressLine3],
                                                              0) AS VARCHAR(10))
                                                              + CAST(ISNULL([AddressLine4],
                                                              0) AS VARCHAR(10))
                                                              + CAST(ISNULL([AddressLine5],
                                                              0) AS VARCHAR(10))
                                                              + CAST(ISNULL([City],
                                                              0) AS VARCHAR(10))
                                                              + CAST(ISNULL([State],
                                                              0) AS VARCHAR(10))
                                                              + CAST(ISNULL([Country],
                                                              0) AS VARCHAR(10))
                                                              + CAST(ISNULL([ZipCode],
                                                              0) AS VARCHAR(10))
                                                              + CAST(ISNULL([System],
                                                              0) AS VARCHAR(10)) ))),
                          3, 32) AS HashValue
        INTO    #ofac_payee_temp
        FROM    ( SELECT    LTRIM(RTRIM(CompanyLegalName)) CompanyLegalName ,
                            LTRIM(RTRIM(CompanyCode)) CompanyCode ,
                            REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(AddressLine1)),
                                                    CHAR(9), ' '), CHAR(10),
                                            ' '), CHAR(13), ' ') AddressLine1 ,
                            REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(AddressLine2)),
                                                    CHAR(9), ' '), CHAR(10),
                                            ' '), CHAR(13), ' ') AddressLine2 ,
                            REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(AddressLine3)),
                                                    CHAR(9), ' '), CHAR(10),
                                            ' '), CHAR(13), ' ') AddressLine3 ,
                            REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(AddressLine4)),
                                                    CHAR(9), ' '), CHAR(10),
                                            ' '), CHAR(13), ' ') AddressLine4 ,
                            REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(AddressLine5)),
                                                    CHAR(9), ' '), CHAR(10),
                                            ' '), CHAR(13), ' ') AddressLine5 ,
                            REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(City)),
                                                    CHAR(9), ' '), CHAR(10),
                                            ' '), CHAR(13), ' ') City ,
                            REPLACE(REPLACE(REPLACE(LTRIM(RTRIM([State])),
                                                    CHAR(9), ' '), CHAR(10),
                                            ' '), CHAR(13), ' ') [State] ,
                            REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(Country)),
                                                    CHAR(9), ' '), CHAR(10),
                                            ' '), CHAR(13), ' ') Country ,
                            REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(ZipCode)),
                                                    CHAR(9), ' '), CHAR(10),
                                            ' '), CHAR(13), ' ') ZipCode ,
                            [System]
                  FROM      (
			 -- GENIUS
                              SELECT    CASE WHEN LegalName = ''
                                             THEN REPLACE(CompanyName, ',', '')
                                             WHEN REPLACE(LegalName, ',', '') IS NULL
                                             THEN REPLACE(CompanyName, ',', '')
                                             ELSE REPLACE(LegalName, ',', '')
                                        END AS CompanyLegalName ,
                                        CONVERT(VARCHAR, CompanyCode) AS CompanyCode ,
                                        REPLACE(REPLACE(AddressLine1,
                                                        'Uncoded', ''), ',',
                                                '') AS AddressLine1 ,
                                        REPLACE(REPLACE(AddressLine2,
                                                        'Uncoded', ''), ',',
                                                '') AS AddressLine2 ,
                                        REPLACE(REPLACE(AddressLine3,
                                                        'Uncoded', ''), ',',
                                                '') AS AddressLine3 ,
                                        REPLACE(REPLACE(AddressLine4,
                                                        'Uncoded', ''), ',',
                                                '') AS AddressLine4 ,
                                        REPLACE(REPLACE(AddressLine5,
                                                        'Uncoded', ''), ',',
                                                '') AS AddressLine5 ,
                                        '' AS City ,
                                        REPLACE(DomicileStateName, 'Uncoded',
                                                '') AS State ,
                                        REPLACE(DomicileCountryName, 'Uncoded',
                                                '') AS Country ,
                                        REPLACE(PostalCode, 'Uncoded', '') AS ZipCode ,
                                        'GENIUS' AS System
                              FROM      EDW_Staging.dbo.tmp_Company8
                              WHERE     PayeeFlag = 'Y'
                              UNION ALL	
				-- PAYEE
                              SELECT    REPLACE(LTRIM(RTRIM(ISNULL(NAME1, '')))
                                                + ' '
                                                + LTRIM(RTRIM(ISNULL(NAME2, ''))),
                                                ',', '') AS LegalName ,
                                        'DRPY' + CAST(PAYEE_ID AS VARCHAR(10)) AS CompanyCode ,
                                        LTRIM(RTRIM(ISNULL(ADDRESS1, ''))) AS AddressLine1 ,
                                        LTRIM(RTRIM(ISNULL(ADDRESS2, ''))) AS AddressLine2 ,
                                        LTRIM(RTRIM(ISNULL(CITY, ''))) AS AddressLine3 ,
                                        LTRIM(RTRIM(ISNULL(STATE_CODE, ''))) AS AddressLine4 ,
                                        RTRIM(LTRIM(RTRIM(ISNULL(ZIP_CODE, '')))
                                              + ' '
                                              + LTRIM(RTRIM(ISNULL(COUNTRY_CODE,
                                                              '')))) AS AddressLine5 ,
                                        '' AS City ,
                                        LTRIM(RTRIM(ISNULL(STATE_CODE,
                                                           'Uncoded'))) AS DomicileState ,
                                        ISNULL(COUNTRY_CODE, 'Uncoded') AS DomicileCountry ,
                                        LTRIM(RTRIM(ISNULL(ZIP_CODE, 'Uncoded'))) AS PostalCode ,
                                        'IVOS' AS System
                              FROM      SRC_DRW_DB.dbo.V_EDW_CLAIM_PAYEE
                              UNION ALL
							  -- OPENBOX
                              SELECT DISTINCT
                                        py.PAYEE_LEGEL_NM COLLATE DATABASE_DEFAULT AS Payee_Legal_Name ,
                                        py.PAYEE_CD COLLATE DATABASE_DEFAULT AS Payee_Code ,
                                        py.PAYEE_ADDR_LN_1 COLLATE DATABASE_DEFAULT AS Payee_Address_Line1 ,
                                        py.PAYEE_ADDR_LN_2 COLLATE DATABASE_DEFAULT AS Payee_Address_Line2 ,
                                        py.PAYEE_ADDR_LN_3 COLLATE DATABASE_DEFAULT AS Payee_Address_Line3 ,
                                        py.PAYEE_ADDR_LN_4 COLLATE DATABASE_DEFAULT AS Payee_Address_Line4 ,
                                        py.PAYEE_ADDR_LN_5 COLLATE DATABASE_DEFAULT AS Payee_Address_Line5 ,
                                        '' AS City ,
                                        py.PAYEE_ST COLLATE DATABASE_DEFAULT AS DomicileState ,
                                        py.PAYEE_CTRY COLLATE DATABASE_DEFAULT AS DomicileCountry ,
                                        py.PAYEE_POST_CD COLLATE DATABASE_DEFAULT AS PostalCode ,
                                        'OPENBOX' AS System
                              FROM      EDW_PREPROD.dbo.MAP_PAYEE_EDW py
                              WHERE     PAYEE_CD LIKE 'LR[0-9]%'
                                        AND ( PAYEE_ADDR_LN_1 <> 'Uncoded'
                                              OR PAYEE_CTRY <> 'Uncoded'
                                            )
                            ) t1
                  WHERE     t1.CompanyLegalName <> 'Uncoded'
                ) x;


        INSERT  INTO EDW_PREPROD.dbo.OFAC_PAYEE
                ( CompanyLegalName ,
                  CompanyCode ,
                  AddressLine1 ,
                  AddressLine2 ,
                  AddressLine3 ,
                  AddressLine4 ,
                  AddressLine5 ,
                  City ,
                  State ,
                  Country ,
                  ZipCode ,
                  System ,
                  HashValue
                )
                SELECT  CompanyLegalName ,
                        CompanyCode ,
                        AddressLine1 ,
                        AddressLine2 ,
                        AddressLine3 ,
                        AddressLine4 ,
                        AddressLine5 ,
                        City ,
                        State ,
                        Country ,
                        ZipCode ,
                        System ,
                        HashValue
                FROM    (
       MERGE EDW_PREPROD.dbo.OFAC_PAYEE t
       USING #ofac_payee_temp s
       ON t.CompanyCode = s.CompanyCode COLLATE DATABASE_DEFAULT
        AND t.System = s.System COLLATE DATABASE_DEFAULT
       WHEN NOT MATCHED THEN
        INSERT ( CompanyLegalName ,
                 CompanyCode ,
                 AddressLine1 ,
                 AddressLine2 ,
                 AddressLine3 ,
                 AddressLine4 ,
                 AddressLine5 ,
                 City ,
                 State ,
                 Country ,
                 ZipCode ,
                 System ,
                 HashValue
               )
        VALUES ( s.CompanyLegalName ,
                 s.CompanyCode ,
                 s.AddressLine1 ,
                 s.AddressLine2 ,
                 s.AddressLine3 ,
                 s.AddressLine4 ,
                 s.AddressLine5 ,
                 s.City ,
                 s.State ,
                 s.Country ,
                 s.ZipCode ,
                 s.System ,
                 s.HashValue
               )
       WHEN MATCHED 
		AND t.HashValue <> s.HashValue COLLATE DATABASE_DEFAULT
        AND t.IsCurrent = 1 THEN
        UPDATE SET
               t.ModifyDateTime = GETDATE() ,
               t.IsCurrent = 0
       OUTPUT
        $Action Action_Out ,
        s.CompanyLegalName ,
        s.CompanyCode ,
        s.AddressLine1 ,
        s.AddressLine2 ,
        s.AddressLine3 ,
        s.AddressLine4 ,
        s.AddressLine5 ,
        s.City ,
        s.State ,
        s.Country ,
        s.ZipCode ,
        s.System ,
        s.HashValue
) AS MERGE_OUT
                WHERE   MERGE_OUT.Action_Out = 'UPDATE';



        IF OBJECT_ID('tempdb..#ofac_payee_temp') IS NOT NULL
            DROP TABLE #ofac_payee_temp;



						
		/*Gather info for etl_controller*/
			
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

        SET @vs_user_message = 'Error: Loading destination_table_name between '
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

