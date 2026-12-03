-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_ELTO_GENIUS


CREATE PROCEDURE dbo.usp_load_LOOKUP_ELTO_GENIUS
AS

 /*****************************************************************************
	**		Name:	dbo.usp_load_LOOKUP_ELTO_GENIUS
	**		Desc:	This proc loads data into
	**          EDW_PREPROD.dbo.LOOKUP_ELTO_GENIUS.
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		01/28/2015	Robert Mc Gonigle  Initial version.
	**                                   Separated each table load out of
	**                                   EDW_Staging.SSIS.usp_STG_Lookup_Tables_Build_Others
	**                                   into individual stored procs in EDW_PREPROD.
	**                                   AccuRev 1210, INC0187529, CCB #4695.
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

			-- GENIUS ELTO
        TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_ELTO_GENIUS;

        INSERT  INTO EDW_PREPROD.dbo.LOOKUP_ELTO_GENIUS
                SELECT DISTINCT
                        LTRIM(RTRIM(MAPORF)) COLLATE Latin1_General_CI_AI AS PolicyNumber ,
                        CONVERT(VARCHAR(20), NULL) AS PolicyStub ,
                        mamati AS PolicyName ,
                        maicdt AS InceptionDateGenius ,
                        MAEKDT AS ExpiryDateGenius ,
                        CONVERT(DATETIME, NULL) AS InceptionDate ,
                        CONVERT(DATETIME, NULL) AS ExpiryDate ,
                        CONVERT(DATETIME, NULL) AS MinInceptionDate ,
                        CONVERT(DATETIME, NULL) AS MinExpiryDate ,
                        MAMAC1 AS DeptCode ,
                        MAMAPC AS ProductCode ,
                        MACNCD AS IssuingCompany ,
                        MAPNSN AS AssuredCode ,
                        asdnc.NCLHNM AS AssuredName ,
                        CASE SUBSTRING(asdnarr.NRNRNR, 5, 1)
                          WHEN 'Y' THEN 'Yes'
                          ELSE 'No'
                        END AS Assured_ERNExempt ,
                        CASE WHEN SUBSTRING(asdnarr.NRNRNR, 5, 1) = 'N'
                             THEN CONVERT(VARCHAR(25), SUBSTRING(asdnarr.NRNRNR,
                                                              7, 25))
                             ELSE CONVERT(VARCHAR(25), '')
                        END AS Assured_EmployeeNumber ,
                        nk.NKNUDS AS NameInvolvement ,
                        zuni.NINACD AS SubsidiaryNameCode ,
                        subnc.NCLHNM AS SubsidiaryName ,
                        CASE SUBSTRING(subnarr.NRNRNR, 5, 1)
                          WHEN 'Y' THEN 'Yes'
                          ELSE 'No'
                        END AS Subsidiary_ERNExempt ,
                        CASE WHEN SUBSTRING(subnarr.NRNRNR, 5, 1) = 'N'
                             THEN CONVERT(VARCHAR(25), SUBSTRING(subnarr.NRNRNR,
                                                              7, 25))
                             ELSE CONVERT(VARCHAR(25), '')
                        END AS Subsidiary_EmployeeNumber ,
                        ISNULL(REPLACE(CASE WHEN LTRIM(RTRIM(znad.ADADL1)) = ''
                                            THEN ''
                                            ELSE LTRIM(RTRIM(znad.ADADL1))
                                                 + ', '
                                       END
                                       + CASE WHEN LTRIM(RTRIM(znad.ADADL2)) = ''
                                              THEN ''
                                              ELSE LTRIM(RTRIM(znad.ADADL2))
                                                   + ', '
                                         END
                                       + CASE WHEN LTRIM(RTRIM(znad.ADADL3)) = ''
                                              THEN ''
                                              ELSE LTRIM(RTRIM(znad.ADADL3))
                                                   + ', '
                                         END
                                       + CASE WHEN LTRIM(RTRIM(znad.ADADL4)) = ''
                                              THEN ''
                                              ELSE LTRIM(RTRIM(znad.ADADL4))
                                                   + ', '
                                         END
                                       + CASE WHEN LTRIM(RTRIM(znad.ADADL5)) = ''
                                              THEN ''
                                              ELSE LTRIM(RTRIM(znad.ADADL5))
                                                   + ', '
                                         END
                                       + CASE WHEN LTRIM(RTRIM(znad.ADQIAZ)) = ''
                                              THEN ''
                                              ELSE LTRIM(RTRIM(znad.ADQIAZ))
                                         END
                                       + CASE WHEN LTRIM(RTRIM(subarea.AAAADS)) = ''
                                              THEN ''
                                              ELSE ', '
                                                   + LTRIM(RTRIM(subarea.AAAADS))
                                         END, ', ,', ', '), '') AS SubsidiaryAddress ,
                        LTRIM(RTRIM(subarea.AAAADS)) AS SubsidiaryCountry ,
                        KTCTLN AS CoverageName ,
                        LTRIM(RTRIM(znad.ADADL1)) AS SubsidiaryAddressLine1 ,
                        LTRIM(RTRIM(znad.ADADL2)) AS SubsidiaryAddressLine2 ,
                        LTRIM(RTRIM(znad.ADADL3)) AS SubsidiaryAddressLine3 ,
                        LTRIM(RTRIM(znad.ADADL4)) AS SubsidiaryAddressLine4 ,
                        LTRIM(RTRIM(znad.ADADL5)) AS SubsidiaryAddressLine5 ,
                        ISNULL(REPLACE(CASE WHEN LTRIM(RTRIM(znadasd.ADADL1)) = ''
                                            THEN ''
                                            ELSE LTRIM(RTRIM(znadasd.ADADL1))
                                                 + ', '
                                       END
                                       + CASE WHEN LTRIM(RTRIM(znadasd.ADADL2)) = ''
                                              THEN ''
                                              ELSE LTRIM(RTRIM(znadasd.ADADL2))
                                                   + ', '
                                         END
                                       + CASE WHEN LTRIM(RTRIM(znadasd.ADADL3)) = ''
                                              THEN ''
                                              ELSE LTRIM(RTRIM(znadasd.ADADL3))
                                                   + ', '
                                         END
                                       + CASE WHEN LTRIM(RTRIM(znadasd.ADADL4)) = ''
                                              THEN ''
                                              ELSE LTRIM(RTRIM(znadasd.ADADL4))
                                                   + ', '
                                         END
                                       + CASE WHEN LTRIM(RTRIM(znadasd.ADADL5)) = ''
                                              THEN ''
                                              ELSE LTRIM(RTRIM(znadasd.ADADL5))
                                                   + ', '
                                         END
                                       + CASE WHEN LTRIM(RTRIM(znadasd.ADQIAZ)) = ''
                                              THEN ''
                                              ELSE LTRIM(RTRIM(znadasd.ADQIAZ))
                                         END
                                       + CASE WHEN LTRIM(RTRIM(asdarea.AAAADS)) = ''
                                              THEN ''
                                              ELSE ', '
                                                   + LTRIM(RTRIM(asdarea.AAAADS))
                                         END, ', ,', ', '), '') AS AssuredAddress ,
                        LTRIM(RTRIM(asdarea.AAAADS)) AS AssuredCountry ,
                        LTRIM(RTRIM(znadasd.ADADL1)) AS AssuredAddressLine1 ,
                        LTRIM(RTRIM(znadasd.ADADL2)) AS AssuredAddressLine2 ,
                        LTRIM(RTRIM(znadasd.ADADL3)) AS AssuredAddressLine3 ,
                        LTRIM(RTRIM(znadasd.ADADL4)) AS AssuredAddressLine4 ,
                        LTRIM(RTRIM(znadasd.ADADL5)) AS AssuredAddressLine5 ,
                        sd.SFC2CD
                FROM    SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma
                        INNER JOIN ( SELECT DISTINCT
                                            sfmanu ,
                                            sfmase ,
                                            SFC2CD ,
                                            c2.C2C2DS ,
                                            SFSFV1
                                     FROM   SRC_GENIUS_DB.dbo.ZUSFDF00_SectionDetail
                                            INNER JOIN SRC_GENIUS_DB.dbo.ZHC2DF00_Class2 c2 ON c2.C2C2CD = SFC2CD
				---------------------
                                     WHERE  SFC2CD = 'C1T'
				---------------------
                                   ) sd ON sd.SFMANU = MAMANU
                                           AND sd.SFMASE = mamase
				----
                        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZNNADF00_Name asdname ON MAPNSN = asdname.NANACD
                        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZNNQDF00 asdnq ON asdnq.NQNACD = asdname.NANACD
                        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZNNCDF00_CompanyDetail asdnc ON asdnc.NCNACD = asdnq.NQNACD
                                                              AND asdnc.NCNQSQ = asdnq.NQNQSQ
                        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZUNIDF00_NameInvolvement zuni ON zuni.NIMANU = MAMANU
                                                              AND zuni.NIMASE = MAMASE
                                                              AND zuni.NINUCD = 'sub'
                        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZNNADF00_Name subname ON NINACD = subname.NANACD
                        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZNNQDF00 subnq ON subnq.NQNACD = subname.NANACD
                        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZNNCDF00_CompanyDetail subnc ON subnc.NCNACD = subnq.NQNACD
                                                              AND subnc.NCNQSQ = subnq.NQNQSQ
                        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZNNZDF00_NametoAddress subname2 ON subname2.NZNACD = subname.NANACD
                        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZNAQDF00_AddressHeader subname3 ON subname3.AQADCD = subname2.NZADCD
                        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZHAADF00_Area subarea ON subarea.AAAACD = subname3.AQA2CD
                        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine subnarr ON subname.NANRGU = subnarr.NRNRGU
                        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine asdnarr ON asdname.NANRGU = asdnarr.NRNRGU
                        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZHNKDF00_NameUsageType nk ON nk.NKNUCD = zuni.NINUCD
                        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZNADDF00_PostalAddress znad ON znad.ADADCD = AQADCD 
				-- asd
                        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZUNIDF00_NameInvolvement zuniasd ON zuniasd.NIMANU = MAMANU
                                                              AND zuniasd.NIMASE = MAMASE
                                                              AND zuniasd.NINUCD = 'asd'
                        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZNNADF00_Name asdname1 ON zuniasd.NINACD = asdname1.NANACD
                        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZNNZDF00_NametoAddress asdname2 ON asdname2.NZNACD = asdname.NANACD
                        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZNAQDF00_AddressHeader asdname3 ON asdname3.AQADCD = asdname2.NZADCD
                        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZHAADF00_Area asdarea ON asdarea.AAAACD = asdname3.AQA2CD
                        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine asdnarr1 ON asdname.NANRGU = asdnarr.NRNRGU
                        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine asdnarrB ON asdname.NANRGU = asdnarrB.NRNRGU
                        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZHNKDF00_NameUsageType asdnk ON asdnk.NKNUCD = zuniasd.NINUCD
                        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZNADDF00_PostalAddress znadasd ON znadasd.ADADCD = asdname3.AQADCD
                        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage zuco ON MAMANU = COMANU
                                                              AND COMASE = MAMASE
                                                              AND COCTCO = 'EMPL'
                        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZHKTDF00_CoverageType ON COCTCO = KTCTCO 
				-- exclude ELTO submissions
                        INNER JOIN ( SELECT RTSSCD
                                     FROM   SRC_GENIUS_DB.dbo.ZHRTDF00_MasterStatus
                                     WHERE  RTINS1 = 1
                                   ) boundpols ON boundpols.RTSSCD = MASSCD
                                                  AND ( ( sd.SFSFV1 = 'P' ) -- PRIMARY
                                                        OR ( sd.SFSFV1 = 'E' -- EXCESS and attachment point below $5m
                                                             AND MAPORF COLLATE Latin1_General_CI_AI IN (
                                                             SELECT
                                                              policynumber
                                                             FROM
                                                              EDW_PREPROD.dbo.LOOKUP_ELTO_GENIUS_EXCESS )
                                                           )
                                                      )
                ORDER BY 1 ,
                        12


				-- updates
        UPDATE  EDW_PREPROD.dbo.LOOKUP_ELTO_GENIUS
        SET     InceptionDate = edw_staging.dbo.udfOconv(InceptionDateGenius) ,
                ExpiryDate = edw_staging.dbo.udfOconv(ExpiryDateGenius) ,
                MinInceptionDate = edw_staging.dbo.udfOconv(InceptionDateGenius) ,
                MinExpiryDate = edw_staging.dbo.udfOconv(ExpiryDateGenius) ,
                PolicyStub = LEFT(policynumber,
                                  PATINDEX('%/%', PolicyNumber) - 1)

        UPDATE  lkp
        SET     MinInceptionDate = pst.MinInception ,
                MinExpiryDate = pst.MinExpiry
        FROM    EDW_PREPROD.dbo.LOOKUP_ELTO_GENIUS lkp
                INNER JOIN ( SELECT PolicyStub ,
                                    MIN(inceptiondate) AS MinInception ,
                                    MIN(ExpiryDate) AS MinExpiry
                             FROM   EDW_PREPROD.dbo.LOOKUP_ELTO_GENIUS
                             GROUP BY policystub
                           ) pst ON lkp.PolicyStub = pst.PolicyStub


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

