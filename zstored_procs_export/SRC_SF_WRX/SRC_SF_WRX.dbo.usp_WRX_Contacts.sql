-- Database: SRC_SF_WRX
-- Schema: dbo
-- Procedure: usp_WRX_Contacts


CREATE PROCEDURE [dbo].[usp_WRX_Contacts]
AS /*****************************************************************************
	**		Name:	dbo.[usp_WRX_Contacts]
	* Purpose:	Extracts contact data for FrameWRX
	* Created By: tq
	* Created On: 09/27/2016
	* Modified by:
	**
	** tq 9/27/16	Initial Version
	** ----- tp 07/23/2018
	** add logic for data for awcyber policies
	** tp 11/12/2020 Update Owner ID from Jonelle Horta to Maria Long using _ETLControl table
        ** TQ 06/16/2021 Revised logic to only load contacts for the relevant policies, and updated ATT_BRKR_CONT to ATT_BRKR_CONT_EDW
	******************************************************************************/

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

		declare @vs_OwnerID nchar(18)
		
		select  @vs_OwnerID = etlData
		from edw_staging.dbo._ETLControl
		where etlkey = 'SFWRXOwnerID'

		-- get list of contacts 

        IF EXISTS ( SELECT  *
                    FROM    SRC_SF_WRX.dbo.sysobjects
                    WHERE   name = 'FrameWRX_Contacts' )
            DROP TABLE SRC_SF_WRX.dbo.FrameWRX_Contacts;

        SELECT  mpd.PLCY_NBR PolicyNumber ,
                LEFT(mpd.PLCY_NBR, CHARINDEX('/', mpd.PLCY_NBR, 1) - 1) DragonPolicy ,
                mpd.INCEPT__1 PrimaryPolicyEffectiveDate ,
                mpd.BRKR_CD BrokerCode ,
                mpd.BRKR_NAME BrokerName ,
                mpd.BRKR_CONT_CD BrokerContactCode ,
                mpd.BRKR_CONT_NAME BrokerContactName ,
                LEFT(mpd.BRKR_CONT_NAME, CHARINDEX(' ', mpd.BRKR_CONT_NAME, 1)) FirstName ,
                RIGHT(mpd.BRKR_CONT_NAME,
                      LEN(mpd.BRKR_CONT_NAME) - CHARINDEX(' ',
                                                          mpd.BRKR_CONT_NAME,
                                                          1)) LastName ,
                CONVERT(VARCHAR(250),REPLACE(ISNULL(bco.BROKER_CONTACT_PHONE, ''), 'Uncoded', '')) BrokerContactPhone ,
                CONVERT(VARCHAR(250),REPLACE(ISNULL(bco.BROKER_CONTACT_EMAIL, ''), 'Uncoded', '')) BrokerContactEMail ,
                'NONPRIVACY' DataSource
        INTO    SRC_SF_WRX.dbo.FrameWRX_Contacts
        FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
                INNER JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs ON rs.DIRECT_MSTR_PLCY_OID = mpd.BE_ID
                INNER JOIN EDW_PREPROD.dbo.LOOKUP_POLICY_FRAMEWRX wrx ON wrx.PLCY_NBR = mpd.PLCY_NBR
                INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW attp ON attp.MSTR_PLCY_CD = mpd.MSTR_PLCY_CD
                LEFT OUTER JOIN EDW_PREPROD.dbo.LOOKUP_POLICY_STATE polstate ON polstate.[State Name] = mpd.ASSRD_ST
                LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_BRKR_CONT_EDW bco ON bco.BE_ID = mpd.BRKR_CONT
                                                              AND bco.END_DATE = '12/31/9999'
        WHERE   1 = 1
                AND mpd.PLCY_STAT_NAME <> 'Cancelled'
				AND polstate.[State Code] <> 'PRIC3'
                AND ( ( wrx.FRAMEWRX_SERVICES IS NOT NULL )
                      OR ( wrx.framewrx_bound_date IS NOT NULL )
                    )
        GROUP BY mpd.PLCY_NBR ,
                mpd.BRKR_CD ,
                mpd.BRKR_NAME ,
                mpd.BRKR_CONT_CD ,
                mpd.BRKR_CONT_NAME ,
                bco.BROKER_CONTACT_PHONE ,
                bco.BROKER_CONTACT_EMAIL ,
                mpd.INCEPT__1
        UNION ALL 
----
        SELECT  mpd.PLCY_NBR PolicyNumber ,
                LEFT(mpd.PLCY_NBR, CHARINDEX('/', mpd.PLCY_NBR, 1) - 1) DragonPolicy ,
                mpd.INCEPT__1 PrimaryPolicyEffectiveDate ,
                mpd.BRKR_CD BrokerCode ,
                mpd.BRKR_NAME BrokerName ,
                mpd.BRKR_CONT_CD BrokerContactCode ,
                mpd.BRKR_CONT_NAME BrokerContactName ,
                LEFT(mpd.BRKR_CONT_NAME, CHARINDEX(' ', mpd.BRKR_CONT_NAME, 1)) FirstName ,
                RIGHT(mpd.BRKR_CONT_NAME,
                      LEN(mpd.BRKR_CONT_NAME) - CHARINDEX(' ',
                                                          mpd.BRKR_CONT_NAME,
                                                          1)) LastName ,
                CONVERT(VARCHAR(250),REPLACE(ISNULL(bco.BROKER_CONTACT_PHONE, ''), 'Uncoded', '')) BrokerContactPhone ,
                CONVERT(VARCHAR(250),REPLACE(ISNULL(bco.BROKER_CONTACT_EMAIL, ''), 'Uncoded', '')) BrokerContactEMail ,
                'TECHEO' DataSource
        FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
                INNER JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs ON rs.DIRECT_MSTR_PLCY_OID = mpd.BE_ID
                INNER JOIN EDW_PREPROD.dbo.LOOKUP_DRAGON_POLICY_TECHEO wrx ON wrx.PLCY_NBR = mpd.PLCY_NBR
                                                              AND wrx.RISK_MANAGEMENT_SERVICES IS NOT NULL
                INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW attp ON attp.MSTR_PLCY_CD = mpd.MSTR_PLCY_CD
                LEFT OUTER JOIN EDW_PREPROD.dbo.LOOKUP_POLICY_STATE polstate ON polstate.[State Name] = mpd.ASSRD_ST
                LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_BRKR_CONT_EDW bco ON bco.BE_ID = mpd.BRKR_CONT
                                                              AND bco.END_DATE = '12/31/9999'
        WHERE   1 = 1
                AND mpd.PLCY_STAT_NAME <> 'Cancelled'
				AND polstate.[State Code] <> 'PRIC3'
        GROUP BY mpd.PLCY_NBR ,
                mpd.BRKR_CD ,
                mpd.BRKR_NAME ,
                mpd.BRKR_CONT_CD ,
                mpd.BRKR_CONT_NAME ,
                bco.BROKER_CONTACT_PHONE ,
                bco.BROKER_CONTACT_EMAIL ,
                mpd.INCEPT__1
        UNION ALL 
        SELECT  mpd.PLCY_NBR PolicyNumber ,
                LEFT(mpd.PLCY_NBR, CHARINDEX('/', mpd.PLCY_NBR, 1) - 1) DragonPolicy ,
                mpd.INCEPT__1 PrimaryPolicyEffectiveDate ,
                mpd.BRKR_CD BrokerCode ,
                mpd.BRKR_NAME BrokerName ,
                mpd.BRKR_CONT_CD BrokerContactCode ,
                mpd.BRKR_CONT_NAME BrokerContactName ,
                LEFT(mpd.BRKR_CONT_NAME, CHARINDEX(' ', mpd.BRKR_CONT_NAME, 1)) FirstName ,
                RIGHT(mpd.BRKR_CONT_NAME,
                      LEN(mpd.BRKR_CONT_NAME) - CHARINDEX(' ',
                                                          mpd.BRKR_CONT_NAME,
                                                          1)) LastName ,
                CONVERT(VARCHAR(250),REPLACE(ISNULL(bco.BROKER_CONTACT_PHONE, ''), 'Uncoded', '')) BrokerContactPhone ,
                CONVERT(VARCHAR(250),REPLACE(ISNULL(bco.BROKER_CONTACT_EMAIL, ''), 'Uncoded', '')) BrokerContactEMail ,
                'AWCYBER' DataSource
        FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
                INNER JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs ON rs.DIRECT_MSTR_PLCY_OID = mpd.BE_ID
                INNER JOIN EDW_PREPROD.dbo.LOOKUP_DRAGON_POLICY_AWCYBER wrx ON wrx.PLCY_NBR = mpd.PLCY_NBR
                                                              AND wrx.RISK_MANAGEMENT_SERVICES IS NOT NULL
                INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW attp ON attp.MSTR_PLCY_CD = mpd.MSTR_PLCY_CD
                LEFT OUTER JOIN EDW_PREPROD.dbo.LOOKUP_POLICY_STATE polstate ON polstate.[State Name] = mpd.ASSRD_ST
                LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_BRKR_CONT_EDW bco ON bco.BE_ID = mpd.BRKR_CONT
                                                              AND bco.END_DATE = '12/31/9999'
        WHERE   1 = 1
                AND mpd.PLCY_STAT_NAME <> 'Cancelled'
				AND polstate.[State Code] <> 'PRIC3'
        GROUP BY mpd.PLCY_NBR ,
                mpd.BRKR_CD ,
                mpd.BRKR_NAME ,
                mpd.BRKR_CONT_CD ,
                mpd.BRKR_CONT_NAME ,
                bco.BROKER_CONTACT_PHONE ,
                bco.BROKER_CONTACT_EMAIL ,
                mpd.INCEPT__1; 
----


-- 
		-- drop all policy list
        IF EXISTS ( SELECT  *
                    FROM    SRC_SF_WRX.dbo.sysobjects
                    WHERE   name = 'FrameWRX_getAllPolicyList' )
        DROP TABLE SRC_SF_WRX.dbo.FrameWRX_getAllPolicyList;

		

                -------------
                --- get all policy list
                -------------
                select DISTINCT
                LEFT(mpd.PLCY_NBR, CHARINDEX('/', mpd.PLCY_NBR, 1) - 1) DragonPolicy ,
                mpd.INCEPT__1 PrimaryPolicyEffectiveDate ,
                'NONPRIVACY' DataSource
        into SRC_SF_WRX.dbo.FrameWRX_getAllPolicyList
                FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
                INNER JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs ON rs.DIRECT_MSTR_PLCY_OID = mpd.BE_ID
                INNER JOIN EDW_PREPROD.dbo.LOOKUP_POLICY_FRAMEWRX wrx ON wrx.PLCY_NBR = mpd.PLCY_NBR
                INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW attp ON attp.MSTR_PLCY_CD = mpd.MSTR_PLCY_CD
                LEFT OUTER JOIN EDW_PREPROD.dbo.LOOKUP_POLICY_STATE polstate ON polstate.[State Name] = mpd.ASSRD_ST
                LEFT OUTER JOIN EDW_PREPROD.dbo.NAIC_2007 naics ON naics.NAIC_Code = mpd.ASSRD_NAIC
                LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_BRKR_CONT_EDW bco ON bco.BE_ID = mpd.BRKR_CONT
                                                              AND bco.END_DATE = '12/31/9999'
        WHERE   1 = 1
                AND attp.DR = 'Primary'
                AND attp.SUBPRODUCTIONSEGMENTDESC in ( 'Tech E&O' , 'Miscellaneous E&O' )
                AND mpd.PLCY_STAT_NAME <> 'Cancelled'
				AND polstate.[State Code] <> 'PRIC3'
                AND ( ( wrx.FRAMEWRX_SERVICES IS NOT NULL )
                      OR ( wrx.framewrx_bound_date IS NOT NULL ) )
            -------------
        Union ALL
        -------------
        select DISTINCT
                LEFT(mpd.PLCY_NBR, CHARINDEX('/', mpd.PLCY_NBR, 1) - 1) DragonPolicy ,
                mpd.INCEPT__1 PrimaryPolicyEffectiveDate  ,
                'TECHEO' DataSource
        FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
                INNER JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs ON rs.DIRECT_MSTR_PLCY_OID = mpd.BE_ID
                INNER JOIN EDW_PREPROD.dbo.LOOKUP_DRAGON_POLICY_TECHEO wrx ON wrx.PLCY_NBR = mpd.PLCY_NBR
                                                              AND wrx.RISK_MANAGEMENT_SERVICES IS NOT NULL
                INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW attp ON attp.MSTR_PLCY_CD = mpd.MSTR_PLCY_CD
                LEFT OUTER JOIN EDW_PREPROD.dbo.LOOKUP_POLICY_STATE polstate ON polstate.[State Name] = mpd.ASSRD_ST
                LEFT OUTER JOIN EDW_PREPROD.dbo.NAIC_2007 naics ON naics.NAIC_Code = mpd.ASSRD_NAIC
                LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_BRKR_CONT_EDW bco ON bco.BE_ID = mpd.BRKR_CONT
                                                              AND bco.END_DATE = '12/31/9999'
        WHERE   1 = 1
                AND attp.DR = 'Primary'
                AND attp.SUBPRODUCTIONSEGMENTDESC in ( 'Tech E&O' , 'Miscellaneous E&O' )
                AND mpd.PLCY_STAT_NAME <> 'Cancelled'
				AND polstate.[State Code] <> 'PRIC3'
        -------------
        union ALL
        -------------
                select DISTINCT
                LEFT(mpd.PLCY_NBR, CHARINDEX('/', mpd.PLCY_NBR, 1) - 1) DragonPolicy ,
                mpd.INCEPT__1 PrimaryPolicyEffectiveDate  ,
                'AWCYBER' DataSource
                FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
                INNER JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs ON rs.DIRECT_MSTR_PLCY_OID = mpd.BE_ID
                INNER JOIN EDW_PREPROD.dbo.LOOKUP_DRAGON_POLICY_AWCYBER wrx ON wrx.PLCY_NBR = mpd.PLCY_NBR
                                                              AND wrx.RISK_MANAGEMENT_SERVICES IS NOT NULL
                INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW attp ON attp.MSTR_PLCY_CD = mpd.MSTR_PLCY_CD
                LEFT OUTER JOIN EDW_PREPROD.dbo.LOOKUP_POLICY_STATE polstate ON polstate.[State Name] = mpd.ASSRD_ST
                LEFT OUTER JOIN EDW_PREPROD.dbo.NAIC_2007 naics ON naics.NAIC_Code = mpd.ASSRD_NAIC
                LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_BRKR_CONT_EDW bco ON bco.BE_ID = mpd.BRKR_CONT
                                                              AND bco.END_DATE = '12/31/9999'
        WHERE   1 = 1
                AND attp.DR = 'Primary'
                AND attp.SUBPRODUCTIONSEGMENTDESC in ( 'Tech E&O' , 'Miscellaneous E&O' )
                AND mpd.PLCY_STAT_NAME <> 'Cancelled'
				AND polstate.[State Code] <> 'PRIC3'


        -- Drop Existing table
        IF EXISTS ( SELECT  *
                    FROM    SRC_SF_WRX.dbo.sysobjects
                    WHERE   name = 'FrameWRX_getLatestPolicy' )
        DROP TABLE SRC_SF_WRX.dbo.FrameWRX_getLatestPolicy;


        -- get the latest policy based upon effective date 
        SELECT  DragonPolicy dPol ,
                MAX(PrimaryPolicyEffectiveDate) MaxInception
        INTO    SRC_SF_WRX.dbo.FrameWRX_getLatestPolicy
        FROM    SRC_SF_WRX.dbo.FrameWRX_getAllPolicyList
        GROUP BY DragonPolicy;

		
		-- Truncate
		TRUNCATE TABLE SRC_SF_WRX.dbo.Contact_Load;

		-- update AccountId column to avoid truncation
		ALTER TABLE SRC_SF_WRX.dbo.Contact_Load
		ALTER COLUMN [AccountId] NCHAR(50)

		-- Insert data       
        INSERT  INTO SRC_SF_WRX.dbo.Contact_Load
                ( Id ,
                  Error ,
                  AccountId ,
                  Department ,
				  Dragon_Policy__c ,
                  Email ,
                  EmailBouncedDate ,
                  EmailBouncedReason ,
                  Fax ,
                  FirstName ,
                  LastName ,
                  MailingCity ,
                  MailingCountry ,
                  MailingGeocodeAccuracy ,
                  MailingLatitude ,
                  MailingLongitude ,
                  MailingPostalCode ,
                  MailingState ,
                  MailingStreet ,
                  MiddleName ,
                  MobilePhone ,
                  OwnerId ,
                  Phone ,
                  RecordTypeId ,
                  ReportsToId ,
                  Salutation ,
                  Suffix ,
                  Title
                )
                SELECT  Id = NULL ,
                        Error = NULL ,
                        AccountId = 'Dragon_Policy__c:' + DragonPolicy , -- lookup
                        Department = BrokerName ,
						Dragon_Policy__c = DragonPolicy ,
                        Email = LOWER(BrokerContactEMail) ,
                        EmailBouncedDate = NULL ,
                        EmailBouncedReason = NULL ,
                        Fax = NULL ,
                        FirstName = FirstName ,
                        LastName = LastName ,
                        MailingCity = BrokerContactName ,
                        MailingCountry = NULL ,
                        MailingGeocodeAccuracy = NULL ,
                        MailingLatitude = NULL ,
                        MailingLongitude = NULL ,
                        MailingPostalCode = NULL ,
                        MailingState = NULL ,
                        MailingStreet = NULL ,
                        MiddleName = NULL ,
                        MobilePhone = NULL ,
                        OwnerId = @vs_OwnerID ,
                        Phone = BrokerContactPhone ,
                        RecordTypeId = '01261000000key3AAA' ,
                        ReportsToId = NULL ,
                        Salutation = NULL ,
                        Suffix = NULL ,
                        Title = NULL
                FROM    SRC_SF_WRX.dbo.FrameWRX_Contacts wrxc
                        INNER JOIN SRC_SF_WRX.dbo.FrameWRX_getLatestPolicy gl ON gl.dPol = wrxc.DragonPolicy
                                                              AND gl.MaxInception = wrxc.PrimaryPolicyEffectiveDate;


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

