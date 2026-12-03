-- Database: SRC_DRW_DB
-- Schema: SSIS
-- Procedure: usp_DRW_Data_Extracts


CREATE PROCEDURE [SSIS].[usp_DRW_Data_Extracts]
AS

/**********************************************************************************************************
* SP Name:usp_DRW_Data_Extracts
* Parameters:
*
*
* Modified by: Tom Pickrell 11/27/2012 Update proc for subid >= 1000000
*              Tom Pickrell 12/13/2012 Translate state code for Scotland as UKSCO
*              Tom Pickrell 01/14/2013 Translate state code for Isle of Wight as UKIW
*              Tom Pickrell 02/06/2013 Add Puc Code and subenrollees to submission table
*              Tom Pickrell 04/15/2013 Add EXP_DATE_GEN_WARRANTIES to submission table
*              Tom Pickrell 09/09/2013 Add tables DRAGON_COMPANY, DRAGON_MASTER_ACCOUNT, DRAGON_PARTNER
*              Tom Pickrell 09/10/2013 Add tables DRAGON_LOOKUP_SURETY tables
*              Tom Pickrell 02/18/2014 Add sharp account, quota share, auditable flag, rpg account flag, orig curr code and exchange rate to submision table
*              Tom Pickrell 02/18/2014 Add table PRODUCER_DIST_DESIGNATION
*              Tom Pickrell 03/10/2014 Add new_business_runoff to submission table. Add trx reason, comments and processor to transaction table.
*              Tom Pickrell 03/11/2014 Add statusid, underwriterid & subcancellationdate to submission table
*              Tom Pickrell 05/05/2014 Add CATEGORY_ONTARIO, INDUSTRY_CLASS_ONTARIO, INDUSTRY_CLASS_CODE_ONTARIO, INDUSTRY_STD_EXP_TYPE_ONTARIO & EXPOSURE_UNITS_ONTARIO to submission table
*              Tom Pickrell 10/08/2014 Update prod dept code to C6 for policy 0309-1722-P/1320745
*              Edwin Ignaci 12/18/2014 Add STACKED, STACKED_OVER_SUBID, MIN_EARN, MIN_EARN_PCT
*              Edwin Ignaci 01/14/2015 Add DW_POLICY_1TOM, DW_INCREASE_LIMIT_FACTORS TABLE ADDED
*				Tom Pickrell 02/17/2015 Convert carrier AWSLIC to DSI
*				Tom Pickrell 03/11/2015 Add EARN_FULLY_AT_INCEPTION
*				Edwin Ignaci 03/19/2015 Add Policy_Procedure_Id
*				Edwin Ignaci 04/27/2015 Add 73 NEW COLUMNS (SUBLIMITS 45-89, SUBDED 21-48) - IssueId: 1392
*				Edwin Ignaci 04/28/2015 Add NON_RENEWABLE_INDICATOR flag
*				Edwin Ignaci 05/20/2015 Add Truncate & Insert script for table: dbo.LOOKUP_POLICY_SME_LIMITS

*				Edwin Ignaci 06/15/2015 Removed Truncate & Insert and Update scripts for the following tables from this procedure
*								and added to SRC_DRW_DB.SSIS.usp_DRW_Data_Extracts_Policy_Tables - Stored Proc.

*				EDW_PREPROD.dbo.DRG_V_DW_EXPOSURES							Sourcing Table:	[AW_SRC].[darwin].[DRG_V_DW_EXPOSURES]
*				EDW_PREPROD.dbo.LOOKUP_DRAGON_COMPANY						Sourcing Table:	[AW_SRC].[darwin].[DRAGON_COMPANY]
*				EDW_PREPROD.dbo.LOOKUP_DRAGON_MASTER_ACCOUNT				Sourcing Table:	[AW_SRC].[darwin].[DRAGON_MASTER_ACCOUNT]
*				EDW_PREPROD.dbo.LOOKUP_DRAGON_PARTNER						Sourcing Table:	[AW_SRC].[darwin].[DRAGON_PARTNER]
*				EDW_PREPROD.dbo.LOOKUP_DRAGON_SURETY_POLICY					Sourcing Table:	[AW_SRC].[darwin].[DW_POLICY_SURETY]
*				EDW_PREPROD.dbo.LOOKUP_DRAGON_SURETY_POLICY_DAILY_VALUES	Sourcing Table:	[AW_SRC].[darwin].[DW_POLICY_SURETY_DAILY_VALUES]
*				EDW_PREPROD.dbo.LOOKUP_DRAGON_SURETY_WIP					Sourcing Table:	[AW_SRC].[darwin].[DW_SURETY_WIP]
*				EDW_PREPROD.dbo.LOOKUP_DRAGON_SURETY_WIP_JOB				Sourcing Table:	[AW_SRC].[darwin].[DW_SURETY_WIP_JOB]
*				EDW_PREPROD.dbo.LOOKUP_DRAGON_SURETY_COMPANY_AGREEMENTS		Sourcing Table:	[AW_SRC].[darwin].[DW_SURETY_COMPANY_AGREEMENTS]
*				EDW_PREPROD.dbo.LOOKUP_DRAGON_SURETY_PRODUCER_AGREEMENTS	Sourcing Table:	[AW_SRC].[darwin].[DW_SURETY_PRODUCER_AGREEMENTS]
*				EDW_PREPROD.dbo.LOOKUP_DRAGON_PRODUCER_DIST_DESIGNATION		Sourcing Table:	[AW_SRC].[darwin].[PRODUCER_DIST_DESIGNATION]
*				EDW_PREPROD.dbo.LOOKUP_INCREASE_LIMIT_FACTORS				Sourcing Table:	[AW_SRC].[darwin].[DW_INCREASE_LIMIT_FACTORS]
*				EDW_PREPROD.DBO.LOOKUP_POLICY_SME_LIMITS					Sourcing Table:	[AW_SRC].[darwin].[DW_POLICY_SME]

*		Edwin Ignaci 16-Jun-2015 Added new column: STOP_LOSS_INDICATOR inserts to SUBMISSION Tables
*		Tom Pickrell 07/17/2015 Convert carrier AWSIC to DNA
*		Edwin Ignaci Aug-12-2015 4 New Columns added to V_EDW_TRANSACTIONS Table Inserts (REINSDESIGNATIONCODE1, REINSURANCE_DESIGNATION, REINSDESIGNATIONCODE2, REINSURANCE_DESIGNATION_2)
*		Edwin Ignaci Sep-28-2015 2 New Columns ORIGINALPOLADMINFEECURRENCY, POLICYADMINFEESAMT added to V_EDW_TRANSACTIONS Table Inserts
*		Edwin Ignaci May 13-2016, 2 new columns added  to Submission Table Select & Inserts (CEDENT_CARRIER, SUBCREATEDBY)
*		Tom Pickrell 07/14/2016 Insert new rows from V_EDW_SUBMISSION_FULL_WITH_CDC_C5 into aw_src.darwin.V_EDW_SUBMISSION table
*		Edwin Ignaci Aug-18-2016 - DR_SUBRETRODATE column added to Submission Tables
*		Edwin Ignaci 19-Sep-2016	SUBPRIORPOLICYNO column added to Submission Tables
*		Edwin Ignaci 07-Dec-2016	CANCELLATION_METHOD column added to Submission Tables
*		Edwin Ignaci 14-Dec-2016	WORKPLACE_HOTLINE, FULL_SRVC_OR_CONTENT_ONLY columns added to Submission Tables
*		Tom Pickrell 01-May-2017	ACC_(NAME,REGION,BRANCH_OFFICE,UNDERWRITER,STATUS,ULTIMATE_DISPOSITION) columns added to Submission Tables
*		Carlos Goncalves 08-Aug-2017	MANAGER column added to Producer Tables
*		Carlos Goncalves 10-Aug-2017 New column added to the V_EDW_TRANSACTIONS
*		Carlos Goncalves 04-Sep-2017 column ACC_CREATED_DATE added to the V_EDW_ACCOUNT
*		Tom Pickrell 30-Jan-2019	SUBDED49 thru SUBDED60 and TRIA_ACCEPTED columns added to Submission Table
*		Tom Pickrell 30-Jan-2019	PREM_W_TRIA_ORIG and PREM_W_TRIA_USD columns added to Transaction Table
*		CDA	     07/17/2019		Add POLICY_ACCOUNT_ZIP
*              	CDA 	     04-Sept-2019 	add dereg indicator from dragon to submission
*               CDA 	     16-Sept-2019 	add SIC from dragon to submission
*		CDA	     24-Sept-2019	add audit cols for submission
*       SekharMandava 08/18/2020 adding FFWW related columns
*		Tom Pickrell 30-Nov-2020	Update L codes for AWW policy 0312-5667 SK Hynix America Inc.
*		Sonal Pathak 09-Jun-2022	Incorporate PRODFEIN column into MERGE of dbo.V_EDW_PRODUCER_FULL_WITH_CDC table
*		Tom Pickrell 15-Aug-2022	Update L codes for AWW policy 0312-5667 subid 3413544 SK Hynix America Inc. - Sept 2022 policy
*		Tom Pickrell 25-Oct-2023	Update L codes for AWW policy 0312-5667 subid 3679277 SK Hynix America Inc. - Sept 2023 policy
*		Tom Pickrell 21-Nov-2024	Update L codes for AWW policy 0312-5667 subid 3953120 SK Hynix America Inc. - Sept 2024 policy, update aslob 90 to 91 for all transactions
*		Tom Pickrell 22-Oct-2025	Update L codes for AWW policy 0312-5667 subid 4218209 SK Hynix America Inc. - Sept 2025 policy
*****************************************************************************************************************************************************************/

  SET NOCOUNT ON
   -- SET ANSI_WARNINGS OFF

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
        @vs_object_name VARCHAR(50),
        @source_rows INT,
		@audit_rows INT

    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY

        BEGIN TRANSACTION

-- ACCOUNT TABLE UPDATE

        SELECT  @audit_rows = rows_processed
        FROM    etl.dbo.etl_controller (NOLOCK)
        WHERE   process_name = 'ssis_load_V_EDW_ACCOUNT'

        SELECT  @source_rows = COUNT(*)
        FROM    AW_SRC.darwin.V_EDW_ACCOUNT

        IF ( @audit_rows = @source_rows )
            BEGIN
				delete from AW_SRC.darwin.V_EDW_ACCOUNT where accid in (
				SELECT delta.accid
				  FROM AW_SRC.darwin.V_EDW_ACCOUNT delta
				  inner join SRC_DRW_DB.dbo.V_EDW_ACCOUNT_FULL_WITH_CDC cdc on delta.accid = cdc.accid
				  where isnull(delta.ACCNAME,'*') = isnull(cdc.ACCNAME,'*') and
						isnull(delta.ACCLEGALNAME,'*') = isnull(cdc.ACCLEGALNAME,'*') and
						isnull(delta.ACCADDRESS1,'*') = isnull(cdc.ACCADDRESS1,'*') and
						isnull(delta.ACCADDRESS2,'*') = isnull(cdc.ACCADDRESS2,'*') and
						isnull(delta.ACCCITY,'*') = isnull(cdc.ACCCITY,'*') and
						isnull(delta.ACCSTATE,'*') = isnull(cdc.ACCSTATE,'*') and
						isnull(delta.ACCZIP,'*') = isnull(cdc.ACCZIP,'*') and
						isnull(delta.ACCZIP4,'*') = isnull(cdc.ACCZIP4,'*') and
						isnull(delta.ACCPHONE,'*') = isnull(cdc.ACCPHONE,'*') and
						isnull(delta.ACCFAX,'*') = isnull(cdc.ACCFAX,'*') and
						isnull(delta.ACCEMAIL,'*') = isnull(cdc.ACCEMAIL,'*') and
						isnull(delta.ACCNFP,'*') = isnull(cdc.ACCNFP,'*') and
						isnull(delta.ACCNAICS,'*') = isnull(cdc.ACCNAICS,'*') and
						isnull(delta.ACCNAICS_CODE,'*') = isnull(cdc.ACCNAICS_CODE,'*') and
						isnull(delta.ACCDANDBNUMBER,'*') = isnull(cdc.ACCDANDBNUMBER,'*') and
						isnull(delta.ACCEIN,'*') = isnull(cdc.ACCEIN,'*') and
						isnull(delta.ACCTICKER,'*') = isnull(cdc.ACCTICKER,'*') and
						isnull(delta.ACCDATEINC,'*') = isnull(cdc.ACCDATEINC,'*') and
						isnull(delta.ACCCOUNTRY,'*') = isnull(cdc.ACCCOUNTRY,'*') and
						isnull(delta.ACC_CREATED_DATE,'19000101') = isnull(cdc.ACC_CREATED_DATE,'19000101'))
            END

            MERGE [SRC_DRW_DB].[dbo].V_EDW_ACCOUNT_FULL_WITH_CDC dest
                USING
                    ( SELECT    ACCID,
                                ACCNAME,
                                ACCLEGALNAME,
                                ACCADDRESS1,
                                ACCADDRESS2,
                                ACCCITY,
                                ACCSTATE,
                                ACCZIP,
                                ACCZIP4,
                                ACCPHONE,
                                ACCFAX,
                                ACCEMAIL,
                                ACCNFP,
                                ACCNAICS,
                                ACCNAICS_CODE,
                                ACCDANDBNUMBER,
                                ACCEIN,
                                ACCTICKER,
                                ACCDATEINC,
                                LASTUPDATEDATE,
                                ACCCOUNTRY,
								ACC_CREATED_DATE
                      FROM      dbo.V_EDW_ACCOUNT_delta
                    ) AS src
                ON dest.accid = src.accid
                WHEN MATCHED
                    THEN UPDATE
                         SET    ACCID = src.ACCID,
                                ACCNAME = src.ACCNAME,
                                ACCLEGALNAME = src.ACCLEGALNAME,
                                ACCADDRESS1 = src.ACCADDRESS1,
                                ACCADDRESS2 = src.ACCADDRESS2,
                                ACCCITY = src.ACCCITY,
                                ACCSTATE = src.ACCSTATE,
                                ACCZIP = src.ACCZIP,
                                ACCZIP4 = src.ACCZIP4,
                                ACCPHONE = src.ACCPHONE,
                                ACCFAX = src.ACCFAX,
                                ACCEMAIL = src.ACCEMAIL,
                                ACCNFP = src.ACCNFP,
                                ACCNAICS = src.ACCNAICS,
                                ACCNAICS_CODE = src.ACCNAICS_CODE,
                                ACCDANDBNUMBER = src.ACCDANDBNUMBER,
                                ACCEIN = src.ACCEIN,
                                ACCTICKER = src.ACCTICKER,
                                ACCDATEINC = src.ACCDATEINC,
                                LASTUPDATEDATE = src.LASTUPDATEDATE,
                                ACCCOUNTRY = src.ACCCOUNTRY,
								ACC_CREATED_DATE = src.ACC_CREATED_DATE
                WHEN NOT MATCHED BY TARGET
                    THEN INSERT (
                                  ACCID,
                                  ACCNAME,
                                  ACCLEGALNAME,
                                  ACCADDRESS1,
                                  ACCADDRESS2,
                                  ACCCITY,
                                  ACCSTATE,
                                  ACCZIP,
                                  ACCZIP4,
                                  ACCPHONE,
                                  ACCFAX,
                                  ACCEMAIL,
                                  ACCNFP,
                                  ACCNAICS,
                                  ACCNAICS_CODE,
                                  ACCDANDBNUMBER,
                                  ACCEIN,
                                  ACCTICKER,
                                  ACCDATEINC,
                                  LASTUPDATEDATE,
                                  ACCCOUNTRY,
								  ACC_CREATED_DATE
                                )
                         VALUES ( src.ACCID,
                                  src.ACCNAME,
                                  src.ACCLEGALNAME,
                                  src.ACCADDRESS1,
                                  src.ACCADDRESS2,
                                  src.ACCCITY,
                                  src.ACCSTATE,
                                  src.ACCZIP,
                                  src.ACCZIP4,
                                  src.ACCPHONE,
                                  src.ACCFAX,
                                  src.ACCEMAIL,
                                  src.ACCNFP,
                                  src.ACCNAICS,
                                  src.ACCNAICS_CODE,
                                  src.ACCDANDBNUMBER,
                                  src.ACCEIN,
                                  src.ACCTICKER,
                                  src.ACCDATEINC,
                                  src.LASTUPDATEDATE,
                                  src.ACCCOUNTRY,
								  src.ACC_CREATED_DATE
                                );



-- PRODUCER TABLE UPDATE

		-- Update the MANAGER in V_EDW_PRODUCER_FULL_WITH_CDC from V_EDW_PRODUCER delta
		UPDATE	pcdc
		SET		pcdc.MANAGER = pdelta.MANAGER
		FROM	SRC_DRW_DB.dbo.V_EDW_PRODUCER_FULL_WITH_CDC pcdc, SRC_DRW_DB.dbo.V_EDW_PRODUCER_delta pdelta
		WHERE	pcdc.PRODID = pdelta.PRODID

        SELECT  @audit_rows = rows_processed
        FROM    etl.dbo.etl_controller (NOLOCK)
        WHERE   process_name = 'ssis_load_V_EDW_PRODUCER'

        SELECT  @source_rows = COUNT(*)
        FROM    AW_SRC.darwin.V_EDW_PRODUCER

        IF ( @audit_rows = @source_rows )
            BEGIN
				delete from AW_SRC.darwin.V_EDW_PRODUCER where PRODID in (
				SELECT delta.PRODID
				  FROM AW_SRC.darwin.V_EDW_PRODUCER delta
				  inner join SRC_DRW_DB.dbo.V_EDW_PRODUCER_FULL_WITH_CDC cdc on delta.PRODID = cdc.PRODID
				  where isnull(delta.PRODNAME,'*') = isnull(cdc.PRODNAME,'*') and
						isnull(delta.PRODGROUP,'*') = isnull(cdc.PRODGROUP,'*') and
						isnull(delta.PRODADDRESS1,'*') = isnull(cdc.PRODADDRESS1,'*') and
						isnull(delta.PRODADDRESS2,'*') = isnull(cdc.PRODADDRESS2,'*') and
						isnull(delta.PRODCITY,'*') = isnull(cdc.PRODCITY,'*') and
						isnull(delta.PRODSTATE,'*') = isnull(cdc.PRODSTATE,'*') and
						isnull(delta.PRODZIP,'*') = isnull(cdc.PRODZIP,'*') and
						isnull(delta.PRODZIP4,'*') = isnull(cdc.PRODZIP4,'*') and
						isnull(delta.PRODPHONE,'*') = isnull(cdc.PRODPHONE,'*') and
						isnull(delta.PRODFAX,'*') = isnull(cdc.PRODFAX,'*') and
						isnull(delta.PRODEMAIL,'*') = isnull(cdc.PRODEMAIL,'*') and
						isnull(delta.PRODTYPE,'*') = isnull(cdc.PRODTYPE,'*') and
						isnull(delta.PROD_DIST_DESIGNATION,'*') = isnull(cdc.PROD_DIST_DESIGNATION,'*') and
						isnull(delta.AGENCY_SL_LICENSE,'*') = isnull(cdc.AGENCY_SL_LICENSE,'*') and
						isnull(delta.PARTNER_TYPE,'*') = isnull(cdc.PARTNER_TYPE,'*') and
						isnull(delta.PRODINTERNALNAME,'*') = isnull(cdc.PRODINTERNALNAME,'*') and
						isnull(delta.PRODZONE,'*') = isnull(cdc.PRODZONE,'*') and
						isnull(delta.PRODFEIN,'*') = isnull(cdc.PRODFEIN,'*') and
						isnull(delta.COUNTRY,'*') = isnull(cdc.COUNTRY,'*'))
            END

           MERGE [SRC_DRW_DB].[dbo].V_EDW_PRODUCER_FULL_WITH_CDC AS dest
            USING
                ( SELECT    PRODID,
                            PRODNAME,
                            PRODGROUP,
                            PRODADDRESS1,
                            PRODADDRESS2,
                            PRODCITY,
                            PRODSTATE,
                            PRODZIP,
                            PRODZIP4,
                            PRODPHONE,
                            PRODFAX,
                            PRODEMAIL,
                            PRODTYPE,
                            PROD_DIST_DESIGNATION,
                            AGENCY_SL_LICENSE,
                            PARTNER_TYPE,
                            PRODINTERNALNAME,
                            PRODZONE,
                            LASTUPDATEDATE,
                            COUNTRY,
							MANAGER,
							PRODFEIN
                  FROM      dbo.V_EDW_PRODUCER_delta
                ) AS src
            ON dest.prodid = src.prodid
            WHEN MATCHED
                THEN UPDATE
                    SET     PRODID = src.PRODID,
                            PRODNAME = src.PRODNAME,
                            PRODGROUP = src.PRODGROUP,
                            PRODADDRESS1 = src.PRODADDRESS1,
                            PRODADDRESS2 = src.PRODADDRESS2,
                            PRODCITY = src.PRODCITY,
                            PRODSTATE = src.PRODSTATE,
                            PRODZIP = src.PRODZIP,
                            PRODZIP4 = src.PRODZIP4,
                            PRODPHONE = src.PRODPHONE,
                            PRODFAX = src.PRODFAX,
                            PRODEMAIL = src.PRODEMAIL,
                            PRODTYPE = src.PRODTYPE,
                            PROD_DIST_DESIGNATION = src.PROD_DIST_DESIGNATION,
                            AGENCY_SL_LICENSE = src.AGENCY_SL_LICENSE,
                            PARTNER_TYPE = src.PARTNER_TYPE,
                            PRODINTERNALNAME = src.PRODINTERNALNAME,
                            PRODZONE = src.PRODZONE,
                            LASTUPDATEDATE = src.LASTUPDATEDATE,
                            COUNTRY = src.COUNTRY,
							MANAGER = src.MANAGER,
							PRODFEIN = src.PRODFEIN
            WHEN NOT MATCHED BY TARGET
                THEN INSERT (
                              PRODID,
                              PRODNAME,
                              PRODGROUP,
                              PRODADDRESS1,
                              PRODADDRESS2,
                              PRODCITY,
                              PRODSTATE,
                              PRODZIP,
                              PRODZIP4,
                              PRODPHONE,
                              PRODFAX,
                              PRODEMAIL,
                              PRODTYPE,
                              PROD_DIST_DESIGNATION,
                              AGENCY_SL_LICENSE,
                              PARTNER_TYPE,
                              PRODINTERNALNAME,
                              PRODZONE,
                              LASTUPDATEDATE,
                              COUNTRY,
							  MANAGER,
							  PRODFEIN

                            )
                    VALUES  ( src.PRODID,
                              src.PRODNAME,
                              src.PRODGROUP,
                              src.PRODADDRESS1,
                              src.PRODADDRESS2,
                              src.PRODCITY,
                              src.PRODSTATE,
                              src.PRODZIP,
                              src.PRODZIP4,
                              src.PRODPHONE,
                              src.PRODFAX,
                              src.PRODEMAIL,
                              src.PRODTYPE,
                              src.PROD_DIST_DESIGNATION,
                              src.AGENCY_SL_LICENSE,
                              src.PARTNER_TYPE,
                              src.PRODINTERNALNAME,
                              src.PRODZONE,
                              src.LASTUPDATEDATE,
                              src.COUNTRY,
							  src.MANAGER,
							  src.PRODFEIN

                            );

-- PRODUCER CONTACT TABLE UPDATE

        SELECT @audit_rows = rows_processed
        FROM etl.dbo.etl_controller (NOLOCK)
        WHERE process_name = 'ssis_load_V_EDW_PRODUCERCONTACT'

        SELECT @source_rows = COUNT(*)
        FROM AW_SRC.darwin.V_EDW_PRODUCERCONTACT

        IF ( @audit_rows = @source_rows )
            BEGIN
				delete from AW_SRC.darwin.V_EDW_PRODUCERCONTACT where PRODCONTACTID in (
				SELECT delta.PRODCONTACTID
				  FROM AW_SRC.darwin.V_EDW_PRODUCERCONTACT delta
				  inner join SRC_DRW_DB.dbo.V_EDW_PRODUCERCONTACT_FULL_WITH_CDC cdc on delta.PRODCONTACTID = cdc.PRODCONTACTID
				  where isnull(delta.PRODCONPRODID,'*') = isnull(cdc.PRODCONPRODID,'*') and
						isnull(delta.PRODCONFIRSTNAME,'*') = isnull(cdc.PRODCONFIRSTNAME,'*') and
						isnull(delta.PRODCONLASTNAME,'*') = isnull(cdc.PRODCONLASTNAME,'*') and
						isnull(delta.PRODCONPHONE,'*') = isnull(cdc.PRODCONPHONE,'*') and
						isnull(delta.PRODCONFAX,'*') = isnull(cdc.PRODCONFAX,'*') and
						isnull(delta.PRODCONEMAIL,'*') = isnull(cdc.PRODCONEMAIL,'*') and
						isnull(delta.PRODCONTITLE,'*') = isnull(cdc.PRODCONTITLE,'*') and
						isnull(delta.PRODCONACTIVE,'*') = isnull(cdc.PRODCONACTIVE,'*'))
            END

MERGE [SRC_DRW_DB].[dbo].V_EDW_PRODUCERCONTACT_FULL_WITH_CDC AS dest
    USING
        ( SELECT    PRODCONTACTID,
                    PRODCONPRODID,
                    PRODCONFIRSTNAME,
                    PRODCONLASTNAME,
                    PRODCONPHONE,
                    PRODCONFAX,
                    PRODCONEMAIL,
                    PRODCONTITLE,
                    PRODCONACTIVE,
                    LASTUPDATEDATE
          FROM      dbo.V_EDW_PRODUCERCONTACT_delta
        ) AS src
    ON dest.PRODCONTACTID = src.PRODCONTACTID
    WHEN MATCHED
        THEN UPDATE
          SET       PRODCONTACTID = src.PRODCONTACTID,
                    PRODCONPRODID = src.PRODCONPRODID,
                    PRODCONFIRSTNAME = src.PRODCONFIRSTNAME,
                    PRODCONLASTNAME = src.PRODCONLASTNAME,
                    PRODCONPHONE = src.PRODCONPHONE,
                    PRODCONFAX = src.PRODCONFAX,
                    PRODCONEMAIL = src.PRODCONEMAIL,
                    PRODCONTITLE = src.PRODCONTITLE,
                    PRODCONACTIVE = src.PRODCONACTIVE,
                    LASTUPDATEDATE = src.LASTUPDATEDATE
    WHEN NOT MATCHED BY TARGET
        THEN INSERT (
                      PRODCONTACTID,
                      PRODCONPRODID,
                      PRODCONFIRSTNAME,
                      PRODCONLASTNAME,
                      PRODCONPHONE,
                      PRODCONFAX,
                      PRODCONEMAIL,
                      PRODCONTITLE,
                      PRODCONACTIVE,
                      LASTUPDATEDATE
                    )
          VALUES    ( src.PRODCONTACTID,
                      src.PRODCONPRODID,
                      src.PRODCONFIRSTNAME,
                      src.PRODCONLASTNAME,
                      src.PRODCONPHONE,
                      src.PRODCONFAX,
                      src.PRODCONEMAIL,
                      src.PRODCONTITLE,
                      src.PRODCONACTIVE,
                      src.LASTUPDATEDATE

                    );


-- SUBMISSION TABLE UPDATE

 delete from aw_src.darwin.V_EDW_SUBMISSION
 where subid in (select subid from [SRC_DRW_DB].[dbo].[V_EDW_SUBMISSION_FULL_WITH_CDC_C5])

 INSERT INTO aw_src.darwin.V_EDW_SUBMISSION
           ([SUBID]
          ,[SUBACCID]
          ,[SUBPRODID]
          ,[SUBPRODCONID]
          ,[SUBSTATUS]
          ,[SUBSTATUSREASON]
          ,[SUBSTATUSCOMMENTS]
          ,[SUBPOLICYNO]
          ,[SUBEFFDATE]
          ,[SUBEXPDATE]
          ,[PRODUCTCODE]
          ,[SUBPRODUCT]
          ,[SUBPRIMARYEXCESS]
          ,[CARRIER_ABBREV]
          ,[SUBCARRIER]
          ,[SUBPUBLIC]
          ,[SUBINDLIMIT]
          ,[SUBAGGLIMIT]
          ,[SUBDED]
          ,[SUBATTACHPOINT]
          ,[SUBEXCESS_PRIMARYRETENTION]
          ,[SUBPARTOFLIMIT]
          ,[SUBPREMIUM]
          ,[SUBCOMMRATE]
          ,[SUBREINSURANCEONLY]
          ,[SUBRENEWALINDICATOR]
          ,[SUBDEFENSEIVO]
          ,[SUBTREATYALLOC]
          ,[REINSDESIGNATIONCODE1]
          ,[FACULTATIVE_REINSURANCE]
          ,[REINSDESIGNATIONCODE2]
          ,[FACULTATIVE_REINSURANCE2]
          ,[SUBUNDFIRSTNAME]
          ,[SUBUNDLASTNAME]
          ,[SOURCE]
          ,[SUBPROGRAM]
          ,[TYPE_OF_ORG]
          ,[TYPE_OF_ORG_ID]
          ,[A_SIDE_DIC]
          ,[SUBADMITTED]
          ,[ASPN]
          ,[SUBCORECRAFT]
          ,[SUBGOALGROUP]
          ,[SUBPLANGROUP]
          ,[SUBLINEOFBUSINESS]
          ,[SUBLEADGROUP]
          ,[SUBBUSINESSTYPE]
          ,[POLICYCOVERAGETYPECODE]
          ,[BRANCHDESC]
          ,[SUBAWLOB]
          ,[SUBAWLOBCODE]
          ,[SUBAWPRODUCTLINE]
          ,[SUBAWT2CODE]
          ,[SUBEDWLOB]
          ,[SUBENTERDATE]
          ,[LASTUPDATEDATE]
          ,[SUBBOUNDDATE]
          ,[NTEE_DESC]
          ,[GENIUSEXPIRINGPOLICYNUM]
          ,[HAZARDGROUP]
          ,[INDUSTRYCLASS]
          ,[CONSTRUCTION]
          ,[POLICYFORM]
          ,[SUBMARKETCAP]
          ,[SUBTOTALASSETS]
          ,[SUBTOTALREVENUE]
          ,[POLICY_HAS_SUBJECTIVITIES]
          ,[SUBJECTIVITIES_FOLLOWUP_DATE]
          ,[SUBNYFTZCLASS]
          ,[SUBNYFTZCODE]
          ,[SURPLUS_LINES_CONTACT_NAME]
          ,[SURPLUS_LINES_AGENCY_NAME]
          ,[SURPLUS_LINES_ADDRESS_1]
          ,[SURPLUS_LINES_ADDRESS_2]
          ,[SURPLUS_LINES_CITY]
          ,[SURPLUS_LINES_STATE]
          ,[SURPLUS_LINES_ZIP_CODE]
          ,[SURPLUS_LINES_LICENSE_NUMBER]
          ,[SURPLUS_LINES_NJ_TRX_NUMBER]
          ,[SURPLUS_LINES_NH_EMP_ID_NUMBER]
          ,[PERIL_FLOOD]
          ,[PERIL_QUAKE]
          ,[PERIL_TERRORISM]
          ,[PERIL_MB]
          ,[SUBPREMOPSATTACH]
          ,[SUBPREMOPSPRIMARYLIMIT]
          ,[SUBPRODUCTSATTACH]
          ,[SUBPRODUCTSPRIMARYLIMIT]
          ,[SUBAUTOATTACH]
          ,[SUBAUTOPRIMARYLIMIT]
          ,[SUBPOLLUTIONATTACH]
          ,[SUBPOLLUTIONPRIMARYLIMIT]
          ,[SUBLIMIT1]
          ,[SUBLIMIT2]
          ,[SUBLIMIT3]
          ,[SUBLIMIT4]
          ,[SUBLIMIT5]
          ,[SUBLIMIT6]
          ,[SUBLIMIT7]
          ,[SUBLIMIT8]
          ,[SUBLIMIT9]
          ,[SUBLIMIT10]
          ,[SUBLIMIT11]
          ,[SUBLIMIT12]
          ,[SUBLIMIT13]
          ,[SUBLIMIT14]
          ,[SUBLIMIT15]
          ,[SUBLIMIT16]
          ,[SUBLIMIT17]
          ,[SUBLIMIT18]
          ,[SUBLIMIT19]
          ,[SUBLIMIT20]
          ,[SUBLIMIT21]
          ,[SUBLIMIT22]
          ,[SUBLIMIT23]
          ,[SUBLIMIT24]
          ,[SUBLIMIT25]
          ,[SUBLIMIT26]
          ,[SUBLIMIT27]
          ,[SUBLIMIT28]
          ,[SUBLIMIT29]
          ,[SUBLIMIT30]
          ,[SUBLIMIT31]
          ,[SUBLIMIT32]
          ,[SUBLIMIT33]
          ,[SUBLIMIT34]
          ,[SUBLIMIT35]
          ,[SUBLIMIT36]
          ,[SUBLIMIT37]
          ,[SUBLIMIT38]
          ,[SUBLIMIT39]
          ,[SUBLIMIT40]
          ,[SUBLIMIT41]
          ,[SUBLIMIT42]
          ,[SUBLIMIT43]
          ,[SUBLIMIT44]
          ,[SUBDED1]
          ,[SUBDED2]
          ,[SUBDED3]
          ,[SUBDED4]
          ,[SUBDED5]
          ,[SUBDED6]
          ,[SUBDED7]
          ,[SUBDED8]
          ,[SUBDED9]
          ,[SUBDED10]
          ,[SUBDED11]
          ,[SUBDED12]
          ,[SUBDED13]
          ,[SUBDED14]
          ,[SUBDED15]
          ,[SUBDED16]
          ,[SUBDED17]
          ,[SUBDED18]
          ,[SUBDED19]
          ,[SUBDED20]
          ,[MIN_QUOTED_PREMIUM]
          ,[SUBPRODUCTIONSEGMENTID]
          ,[SUBPRODUCTIONSEGMENTDESC]
          ,[ACCOUNTCOORDINATOR]
          ,[PROOF_ISSUANCE_DATE]
          ,[ISSUANCE_DATE]
          ,[MIDTERM_ISSUANCE_DATE]
          ,[ISSUE_COMMENT]
          ,[SUBJECTIVITY_ALL_COMPLETE]
          ,[EMAIL_DATE_BROKER]
          ,[NOTES_DUE_DATE]
          ,[NOTES_COMPLETED_SENT_DATE]
          ,[PUC_CODE]
          ,[PUC_DESC]
          ,[SUBENROLLEESNO]
          ,[EXP_DATE_GEN_WARRANTIES]
          ,[SHARP_ACCOUNT]
          ,[SUBQUOTASHARE]
          ,[SUBLAYERPCT]
          ,[AUDITABLE_POLICY]
          ,[RPG_ACCOUNT]
          ,[ORIGINAL_CURRENCY_CODE]
          ,[EXCHANGE_RATE]
          ,[NEW_BUSINESS_RUNOFF]
          ,[STATUSID]
          ,[SUBUNDERWRITERID]
          ,[SUBCANCELLATIONDATE]
          ,[CATEGORY_ONTARIO]
          ,[INDUSTRY_CLASS_ONTARIO]
          ,[INDUSTRY_CLASS_CODE_ONTARIO]
          ,[INDUSTRY_STD_EXP_TYPE_ONTARIO]
          ,[EXPOSURE_UNITS_ONTARIO]
          ,[STACKED]
          ,[STACKED_OVER_SUBID]
          ,[MIN_EARN]
          ,[MIN_EARN_PCT]
          ,[EARN_FULLY_AT_INCEPTION]
          ,[SUBLIMIT45]
          ,[SUBLIMIT46]
          ,[SUBLIMIT47]
          ,[SUBLIMIT48]
          ,[SUBLIMIT49]
          ,[SUBLIMIT50]
          ,[SUBLIMIT51]
          ,[SUBLIMIT52]
          ,[SUBLIMIT53]
          ,[SUBLIMIT54]
          ,[SUBLIMIT55]
          ,[SUBLIMIT56]
          ,[SUBLIMIT57]
          ,[SUBLIMIT58]
          ,[SUBLIMIT59]
          ,[SUBLIMIT60]
          ,[SUBLIMIT61]
          ,[SUBLIMIT62]
          ,[SUBLIMIT63]
          ,[SUBLIMIT64]
          ,[SUBLIMIT65]
          ,[SUBLIMIT66]
          ,[SUBLIMIT67]
          ,[SUBLIMIT68]
          ,[SUBLIMIT69]
          ,[SUBLIMIT70]
          ,[SUBLIMIT71]
          ,[SUBLIMIT72]
          ,[SUBLIMIT73]
          ,[SUBLIMIT74]
          ,[SUBLIMIT75]
          ,[SUBLIMIT76]
          ,[SUBLIMIT77]
          ,[SUBLIMIT78]
          ,[SUBLIMIT79]
          ,[SUBLIMIT80]
          ,[SUBLIMIT81]
          ,[SUBLIMIT82]
          ,[SUBLIMIT83]
          ,[SUBLIMIT84]
          ,[SUBLIMIT85]
          ,[SUBLIMIT86]
          ,[SUBLIMIT87]
          ,[SUBLIMIT88]
          ,[SUBLIMIT89]
          ,[SUBDED21]
          ,[SUBDED22]
          ,[SUBDED23]
          ,[SUBDED24]
          ,[SUBDED25]
          ,[SUBDED26]
          ,[SUBDED27]
          ,[SUBDED28]
          ,[SUBDED29]
          ,[SUBDED30]
          ,[SUBDED31]
          ,[SUBDED32]
          ,[SUBDED33]
          ,[SUBDED34]
          ,[SUBDED35]
          ,[SUBDED36]
          ,[SUBDED37]
          ,[SUBDED38]
          ,[SUBDED39]
          ,[SUBDED40]
          ,[SUBDED41]
          ,[SUBDED42]
          ,[SUBDED43]
          ,[SUBDED44]
          ,[SUBDED45]
          ,[SUBDED46]
          ,[SUBDED47]
          ,[SUBDED48]
          ,[NON_RENEWABLE_INDICATOR]
          ,[STOP_LOSS_INDICATOR]
          ,[CEDENT_CARRIER]
          ,[SUBCREATEDBY]
		  ,[DR_SUBRETRODATE]
		  , SUBPRIORPOLICYNO
		  , CANCELLATION_METHOD
		  , WORKPLACE_HOTLINE
		  , FULL_SRVC_OR_CONTENT_ONLY
		  , ACC_NAME
		  , ACC_REGION
		  , ACC_BRANCH_OFFICE
		  , ACC_UNDERWRITER
		  , ACC_STATUS
		  , ACC_ULTIMATE_DISPOSITION
          ,[SUBDED49]
          ,[SUBDED50]
          ,[SUBDED51]
          ,[SUBDED52]
          ,[SUBDED53]
          ,[SUBDED54]
          ,[SUBDED55]
          ,[SUBDED56]
          ,[SUBDED57]
          ,[SUBDED58]
          ,[SUBDED59]
          ,[SUBDED60]
		  , TRIA_ACCEPTED
	  ,DEREG
	  ,SUBSIC
	  ,[SUBAUDITFREQUENCY]
	  ,[SUBPREMAUDITAPPDATE]
	  ,[SUBPREMAUDITBROKERDATE]
	)
	SELECT [SUBID]
		 ,[SUBACCID]
		 ,[SUBPRODID]
		 ,[SUBPRODCONID]
		 ,[SUBSTATUS]
		 ,[SUBSTATUSREASON]
		 ,[SUBSTATUSCOMMENTS]
		 ,[SUBPOLICYNO]
		 ,[SUBEFFDATE]
		 ,[SUBEXPDATE]
		 ,[PRODUCTCODE]
		 ,[SUBPRODUCT]
		 ,[SUBPRIMARYEXCESS]
		 ,[CARRIER_ABBREV]
		 ,[SUBCARRIER]
		 ,[SUBPUBLIC]
		 ,[SUBINDLIMIT]
		 ,[SUBAGGLIMIT]
		 ,[SUBDED]
		 ,[SUBATTACHPOINT]
		 ,[SUBEXCESS_PRIMARYRETENTION]
		 ,[SUBPARTOFLIMIT]
		 ,[SUBPREMIUM]
		 ,[SUBCOMMRATE]
		 ,[SUBREINSURANCEONLY]
		 ,[SUBRENEWALINDICATOR]
		 ,[SUBDEFENSEIVO]
		 ,[SUBTREATYALLOC]
		 ,[REINSDESIGNATIONCODE1]
		 ,[FACULTATIVE_REINSURANCE]
		 ,[REINSDESIGNATIONCODE2]
		 ,[FACULTATIVE_REINSURANCE2]
		 ,[SUBUNDFIRSTNAME]
		 ,[SUBUNDLASTNAME]
		 ,[SOURCE]
		 ,[SUBPROGRAM]
		 ,[TYPE_OF_ORG]
		 ,[TYPE_OF_ORG_ID]
		 ,[A_SIDE_DIC]
		 ,[SUBADMITTED]
		 ,[ASPN]
		 ,[SUBCORECRAFT]
		 ,[SUBGOALGROUP]
		 ,[SUBPLANGROUP]
		 ,[SUBLINEOFBUSINESS]
		 ,[SUBLEADGROUP]
		 ,[SUBBUSINESSTYPE]
		 ,[POLICYCOVERAGETYPECODE]
		 ,[BRANCHDESC]
		 ,[SUBAWLOB]
		 ,[SUBAWLOBCODE]
		 ,[SUBAWPRODUCTLINE]
		 ,[SUBAWT2CODE]
		 ,[SUBEDWLOB]
		 ,[SUBENTERDATE]
		 ,[LASTUPDATEDATE]
		 ,[SUBBOUNDDATE]
		 ,[NTEE_DESC]
		 ,[GENIUSEXPIRINGPOLICYNUM]
		 ,[HAZARDGROUP]
		 ,[INDUSTRYCLASS]
		 ,[CONSTRUCTION]
		 ,[POLICYFORM]
		 ,[SUBMARKETCAP]
		 ,[SUBTOTALASSETS]
		 ,[SUBTOTALREVENUE]
		 ,[POLICY_HAS_SUBJECTIVITIES]
		 ,[SUBJECTIVITIES_FOLLOWUP_DATE]
		 ,[SUBNYFTZCLASS]
		 ,[SUBNYFTZCODE]
		 ,[SURPLUS_LINES_CONTACT_NAME]
		 ,[SURPLUS_LINES_AGENCY_NAME]
		 ,[SURPLUS_LINES_ADDRESS_1]
		 ,[SURPLUS_LINES_ADDRESS_2]
		 ,[SURPLUS_LINES_CITY]
		 ,[SURPLUS_LINES_STATE]
		 ,[SURPLUS_LINES_ZIP_CODE]
		 ,[SURPLUS_LINES_LICENSE_NUMBER]
		 ,[SURPLUS_LINES_NJ_TRX_NUMBER]
		 ,[SURPLUS_LINES_NH_EMP_ID_NUMBER]
		 ,[PERIL_FLOOD]
		 ,[PERIL_QUAKE]
		 ,[PERIL_TERRORISM]
		 ,[PERIL_MB]
		 ,[SUBPREMOPSATTACH]
		 ,[SUBPREMOPSPRIMARYLIMIT]
		 ,[SUBPRODUCTSATTACH]
		 ,[SUBPRODUCTSPRIMARYLIMIT]
		 ,[SUBAUTOATTACH]
		 ,[SUBAUTOPRIMARYLIMIT]
		 ,[SUBPOLLUTIONATTACH]
		 ,[SUBPOLLUTIONPRIMARYLIMIT]
		 ,[SUBLIMIT1]
		 ,[SUBLIMIT2]
		 ,[SUBLIMIT3]
		 ,[SUBLIMIT4]
		 ,[SUBLIMIT5]
		 ,[SUBLIMIT6]
		 ,[SUBLIMIT7]
		 ,[SUBLIMIT8]
		 ,[SUBLIMIT9]
		 ,[SUBLIMIT10]
		 ,[SUBLIMIT11]
		 ,[SUBLIMIT12]
		 ,[SUBLIMIT13]
		 ,[SUBLIMIT14]
		 ,[SUBLIMIT15]
		 ,[SUBLIMIT16]
		 ,[SUBLIMIT17]
		 ,[SUBLIMIT18]
		 ,[SUBLIMIT19]
		 ,[SUBLIMIT20]
		 ,[SUBLIMIT21]
		 ,[SUBLIMIT22]
		 ,[SUBLIMIT23]
		 ,[SUBLIMIT24]
		 ,[SUBLIMIT25]
		 ,[SUBLIMIT26]
		 ,[SUBLIMIT27]
		 ,[SUBLIMIT28]
		 ,[SUBLIMIT29]
		 ,[SUBLIMIT30]
		 ,[SUBLIMIT31]
		 ,[SUBLIMIT32]
		 ,[SUBLIMIT33]
		 ,[SUBLIMIT34]
		 ,[SUBLIMIT35]
		 ,[SUBLIMIT36]
		 ,[SUBLIMIT37]
		 ,[SUBLIMIT38]
		 ,[SUBLIMIT39]
		 ,[SUBLIMIT40]
		 ,[SUBLIMIT41]
		 ,[SUBLIMIT42]
		 ,[SUBLIMIT43]
		 ,[SUBLIMIT44]
		 ,[SUBDED1]
		 ,[SUBDED2]
		 ,[SUBDED3]
		 ,[SUBDED4]
		 ,[SUBDED5]
		 ,[SUBDED6]
		 ,[SUBDED7]
		 ,[SUBDED8]
		 ,[SUBDED9]
		 ,[SUBDED10]
		 ,[SUBDED11]
		 ,[SUBDED12]
		 ,[SUBDED13]
		 ,[SUBDED14]
		 ,[SUBDED15]
		 ,[SUBDED16]
		 ,[SUBDED17]
		 ,[SUBDED18]
		 ,[SUBDED19]
		 ,[SUBDED20]
		 ,[MIN_QUOTED_PREMIUM]
		 ,[SUBPRODUCTIONSEGMENTID]
		 ,[SUBPRODUCTIONSEGMENTDESC]
		 ,[ACCOUNTCOORDINATOR]
		 ,[PROOF_ISSUANCE_DATE]
		 ,[ISSUANCE_DATE]
		 ,[MIDTERM_ISSUANCE_DATE]
		 ,[ISSUE_COMMENT]
		 ,[SUBJECTIVITY_ALL_COMPLETE]
		 ,[EMAIL_DATE_BROKER]
		 ,[NOTES_DUE_DATE]
		 ,[NOTES_COMPLETED_SENT_DATE]
		 ,[PUC_CODE]
		 ,[PUC_DESC]
		 ,[SUBENROLLEESNO]
		 ,[EXP_DATE_GEN_WARRANTIES]
		 ,[SHARP_ACCOUNT]
		 ,[SUBQUOTASHARE]
		 ,[SUBLAYERPCT]
		 ,[AUDITABLE_POLICY]
		 ,[RPG_ACCOUNT]
		 ,[ORIGINAL_CURRENCY_CODE]
		 ,[EXCHANGE_RATE]
		 ,[NEW_BUSINESS_RUNOFF]
		 ,[STATUSID]
		 ,[SUBUNDERWRITERID]
		 ,[SUBCANCELLATIONDATE]
		 ,[CATEGORY_ONTARIO]
		 ,[INDUSTRY_CLASS_ONTARIO]
		 ,[INDUSTRY_CLASS_CODE_ONTARIO]
		 ,[INDUSTRY_STD_EXP_TYPE_ONTARIO]
		 ,[EXPOSURE_UNITS_ONTARIO]
		 ,[STACKED]
		 ,[STACKED_OVER_SUBID]
		 ,[MIN_EARN]
		 ,[MIN_EARN_PCT]
		 ,[EARN_FULLY_AT_INCEPTION]
		 ,[SUBLIMIT45]
		 ,[SUBLIMIT46]
		 ,[SUBLIMIT47]
		 ,[SUBLIMIT48]
		 ,[SUBLIMIT49]
		 ,[SUBLIMIT50]
		 ,[SUBLIMIT51]
		 ,[SUBLIMIT52]
		 ,[SUBLIMIT53]
		 ,[SUBLIMIT54]
		 ,[SUBLIMIT55]
		 ,[SUBLIMIT56]
		 ,[SUBLIMIT57]
		 ,[SUBLIMIT58]
		 ,[SUBLIMIT59]
		 ,[SUBLIMIT60]
		 ,[SUBLIMIT61]
		 ,[SUBLIMIT62]
		 ,[SUBLIMIT63]
		 ,[SUBLIMIT64]
		 ,[SUBLIMIT65]
		 ,[SUBLIMIT66]
		 ,[SUBLIMIT67]
		 ,[SUBLIMIT68]
		 ,[SUBLIMIT69]
		 ,[SUBLIMIT70]
		 ,[SUBLIMIT71]
		 ,[SUBLIMIT72]
		 ,[SUBLIMIT73]
		 ,[SUBLIMIT74]
		 ,[SUBLIMIT75]
		 ,[SUBLIMIT76]
		 ,[SUBLIMIT77]
		 ,[SUBLIMIT78]
		 ,[SUBLIMIT79]
		 ,[SUBLIMIT80]
		 ,[SUBLIMIT81]
		 ,[SUBLIMIT82]
		 ,[SUBLIMIT83]
		 ,[SUBLIMIT84]
		 ,[SUBLIMIT85]
		 ,[SUBLIMIT86]
		 ,[SUBLIMIT87]
		 ,[SUBLIMIT88]
		 ,[SUBLIMIT89]
		 ,[SUBDED21]
		 ,[SUBDED22]
		 ,[SUBDED23]
		 ,[SUBDED24]
		 ,[SUBDED25]
		 ,[SUBDED26]
		 ,[SUBDED27]
		 ,[SUBDED28]
		 ,[SUBDED29]
		 ,[SUBDED30]
		 ,[SUBDED31]
		 ,[SUBDED32]
		 ,[SUBDED33]
		 ,[SUBDED34]
		 ,[SUBDED35]
		 ,[SUBDED36]
		 ,[SUBDED37]
		 ,[SUBDED38]
		 ,[SUBDED39]
		 ,[SUBDED40]
		 ,[SUBDED41]
		 ,[SUBDED42]
		 ,[SUBDED43]
		 ,[SUBDED44]
		 ,[SUBDED45]
		 ,[SUBDED46]
		 ,[SUBDED47]
		 ,[SUBDED48]
		 ,[NON_RENEWABLE_INDICATOR]
		 ,[STOP_LOSS_INDICATOR] COLLATE SQL_Latin1_General_CP1_CI_AS
		 ,[CEDENT_CARRIER]
		 ,[SUBCREATEDBY]
		 ,[DR_SUBRETRODATE]
		 , SUBPRIORPOLICYNO
		 , CANCELLATION_METHOD
		 , WORKPLACE_HOTLINE
		 , FULL_SRVC_OR_CONTENT_ONLY
		 , ACC_NAME
		 , ACC_REGION
		 , ACC_BRANCH_OFFICE
		 , ACC_UNDERWRITER
		 , ACC_STATUS
		 , ACC_ULTIMATE_DISPOSITION
		 ,[SUBDED49]
		 ,[SUBDED50]
		 ,[SUBDED51]
		 ,[SUBDED52]
		 ,[SUBDED53]
		 ,[SUBDED54]
		 ,[SUBDED55]
		 ,[SUBDED56]
		 ,[SUBDED57]
		 ,[SUBDED58]
		 ,[SUBDED59]
		 ,[SUBDED60]
		 , TRIA_ACCEPTED
		 , DEREG
		 , SUBSIC
	  	 ,[SUBAUDITFREQUENCY]
	  	 ,[SUBPREMAUDITAPPDATE]
	  	 ,[SUBPREMAUDITBROKERDATE]

FROM  [SRC_DRW_DB].[dbo].[V_EDW_SUBMISSION_FULL_WITH_CDC_C5]
where [LASTUPDATEDATE] >= DATEADD(day,DATEDIFF(day,0,GETDATE())-4,0)


MERGE [SRC_DRW_DB].[dbo].V_EDW_SUBMISSION_FULL_WITH_CDC AS dest
    USING
        ( SELECT    SUBID,
                    SUBACCID,
                    SUBPRODID,
                    SUBPRODCONID,
                    SUBSTATUS,
                    SUBSTATUSREASON,
                    SUBSTATUSCOMMENTS,
                    SUBPOLICYNO,
                    SUBEFFDATE,
                    SUBEXPDATE,
                    PRODUCTCODE,
                    SUBPRODUCT,
                    SUBPRIMARYEXCESS,
                    CARRIER_ABBREV,
                    SUBCARRIER,
                    SUBPUBLIC,
                    SUBINDLIMIT,
                    SUBAGGLIMIT,
                    SUBDED,
                    SUBATTACHPOINT,
                    SUBEXCESS_PRIMARYRETENTION,
                    SUBPARTOFLIMIT,
                    SUBPREMIUM,
                    SUBCOMMRATE,
                    SUBREINSURANCEONLY,
                    SUBRENEWALINDICATOR,
                    SUBDEFENSEIVO,
                    SUBTREATYALLOC,
                    SUBUNDFIRSTNAME,
                    SUBUNDLASTNAME,
                    SOURCE,
                    SUBPROGRAM,
                    TYPE_OF_ORG,
                    TYPE_OF_ORG_ID,
                    A_SIDE_DIC,
                    SUBADMITTED,
                    ASPN,
                    SUBCORECRAFT,
                    SUBGOALGROUP,
                    SUBPLANGROUP,
                    SUBLINEOFBUSINESS,
                    SUBLEADGROUP,
                    SUBBUSINESSTYPE,
                    POLICYCOVERAGETYPECODE,
                    BRANCHDESC,
                    SUBAWLOB,
                    SUBAWLOBCODE,
                    SUBAWPRODUCTLINE,
                    SUBAWT2CODE,
                    SUBEDWLOB,
                    SUBENTERDATE,
                    LASTUPDATEDATE,
                    SUBBOUNDDATE,
                    NTEE_DESC,
                    GENIUSEXPIRINGPOLICYNUM,
                    HAZARDGROUP,
                    INDUSTRYCLASS,
                    POLICYFORM,
                    SUBMARKETCAP,
                    SUBTOTALASSETS,
                    SUBTOTALREVENUE,
                    POLICY_HAS_SUBJECTIVITIES,
                    SUBJECTIVITIES_FOLLOWUP_DATE,
                    SUBNYFTZCLASS,
                    SUBNYFTZCODE,
                    SURPLUS_LINES_CONTACT_NAME,
                    SURPLUS_LINES_AGENCY_NAME,
                    SURPLUS_LINES_ADDRESS_1,
                    SURPLUS_LINES_ADDRESS_2,
                    SURPLUS_LINES_CITY,
                    SURPLUS_LINES_STATE,
                    SURPLUS_LINES_ZIP_CODE,
                    SURPLUS_LINES_LICENSE_NUMBER,
                    SURPLUS_LINES_NJ_TRX_NUMBER,
                    SURPLUS_LINES_NH_EMP_ID_NUMBER,
                    SUBPREMOPSATTACH,
                    SUBPREMOPSPRIMARYLIMIT,
                    SUBPRODUCTSATTACH,
                    SUBPRODUCTSPRIMARYLIMIT,
                    SUBAUTOATTACH,
                    SUBAUTOPRIMARYLIMIT,
                    PERIL_FLOOD,
                    PERIL_QUAKE,
                    PERIL_TERRORISM,
                    PERIL_MB,
                    CONSTRUCTION,
                    SUBPOLLUTIONATTACH,
                    SUBPOLLUTIONPRIMARYLIMIT,
                    SUBLIMIT37,
                    SUBLIMIT38,
                    SUBLIMIT39,
                    SUBLIMIT40,
                    SUBLIMIT41,
                    SUBLIMIT42,
                    SUBLIMIT43,
                    SUBLIMIT44,
                    SUBDED18,
                    SUBDED19,
                    SUBDED20,
                    FACULTATIVE_REINSURANCE,
                    FACULTATIVE_REINSURANCE2,
                    SUBPRODUCTIONSEGMENTID,
                    SUBPRODUCTIONSEGMENTDESC,
                    REINSDESIGNATIONCODE1,
                    REINSDESIGNATIONCODE2,
                    SUBLIMIT1,
                    SUBLIMIT2,
                    SUBLIMIT3,
                    SUBLIMIT4,
                    SUBLIMIT5,
                    SUBLIMIT6,
                    SUBLIMIT7,
                    SUBLIMIT8,
                    SUBLIMIT9,
                    SUBLIMIT10,
                    SUBLIMIT11,
                    SUBLIMIT12,
                    SUBLIMIT13,
                    SUBLIMIT14,
                    SUBLIMIT15,
                    SUBLIMIT16,
                    SUBLIMIT17,
                    SUBLIMIT18,
                    SUBLIMIT19,
                    SUBLIMIT20,
                    SUBLIMIT21,
                    SUBLIMIT22,
                    SUBLIMIT23,
                    SUBLIMIT24,
                    SUBLIMIT25,
                    SUBLIMIT26,
                    SUBLIMIT27,
                    SUBLIMIT28,
                    SUBLIMIT29,
                    SUBLIMIT30,
                    SUBLIMIT31,
                    SUBLIMIT32,
                    SUBLIMIT33,
                    SUBLIMIT34,
                    SUBLIMIT35,
                    SUBLIMIT36,
                    SUBDED1,
                    SUBDED2,
                    SUBDED3,
                    SUBDED4,
                    SUBDED5,
                    SUBDED6,
                    SUBDED7,
                    SUBDED8,
                    SUBDED9,
                    SUBDED10,
                    SUBDED11,
                    SUBDED12,
                    SUBDED13,
                    SUBDED14,
                    SUBDED15,
                    SUBDED16,
                    SUBDED17,
                    MIN_QUOTED_PREMIUM,
                    PROOF_ISSUANCE_DATE,
                    ISSUANCE_DATE,
                    MIDTERM_ISSUANCE_DATE,
                    ISSUE_COMMENT,
                    SUBJECTIVITY_ALL_COMPLETE,
                    EMAIL_DATE_BROKER,
                    NOTES_DUE_DATE,
                    NOTES_COMPLETED_SENT_DATE,
                    ACCOUNTCOORDINATOR,
                    PUC_CODE,
                    PUC_DESC,
                    SUBENROLLEESNO,
                    EXP_DATE_GEN_WARRANTIES,
                    SHARP_ACCOUNT,
                    SUBQUOTASHARE,
                    SUBLAYERPCT,
                    AUDITABLE_POLICY,
                    RPG_ACCOUNT,
                    ORIGINAL_CURRENCY_CODE,
                    EXCHANGE_RATE,
                    NEW_BUSINESS_RUNOFF,
                    STATUSID,
                    SUBUNDERWRITERID,
                    SUBCANCELLATIONDATE,
                    CATEGORY_ONTARIO,
                    INDUSTRY_CLASS_ONTARIO,
                    INDUSTRY_CLASS_CODE_ONTARIO,
                    INDUSTRY_STD_EXP_TYPE_ONTARIO,
                    EXPOSURE_UNITS_ONTARIO,
                    STACKED,
                    STACKED_OVER_SUBID,
                    MIN_EARN,
                    MIN_EARN_PCT,
                    EARN_FULLY_AT_INCEPTION

					-- 73 NEW COLUMNS ADDED  27/04/2015, IssueId:1392
				 ,[SUBLIMIT45]
				 ,[SUBLIMIT46]
				 ,[SUBLIMIT47]
				 ,[SUBLIMIT48]
				 ,[SUBLIMIT49]
				 ,[SUBLIMIT50]
				 ,[SUBLIMIT51]
				 ,[SUBLIMIT52]
				 ,[SUBLIMIT53]
				 ,[SUBLIMIT54]
				 ,[SUBLIMIT55]
				 ,[SUBLIMIT56]
				 ,[SUBLIMIT57]
				 ,[SUBLIMIT58]
				 ,[SUBLIMIT59]
				 ,[SUBLIMIT60]
				 ,[SUBLIMIT61]
				 ,[SUBLIMIT62]
				 ,[SUBLIMIT63]
				 ,[SUBLIMIT64]
				 ,[SUBLIMIT65]
				 ,[SUBLIMIT66]
				 ,[SUBLIMIT67]
				 ,[SUBLIMIT68]
				 ,[SUBLIMIT69]
				 ,[SUBLIMIT70]
				 ,[SUBLIMIT71]
				 ,[SUBLIMIT72]
				 ,[SUBLIMIT73]
				 ,[SUBLIMIT74]
				 ,[SUBLIMIT75]
				 ,[SUBLIMIT76]
				 ,[SUBLIMIT77]
				 ,[SUBLIMIT78]
				 ,[SUBLIMIT79]
				 ,[SUBLIMIT80]
				 ,[SUBLIMIT81]
				 ,[SUBLIMIT82]
				 ,[SUBLIMIT83]
				 ,[SUBLIMIT84]
				 ,[SUBLIMIT85]
				 ,[SUBLIMIT86]
				 ,[SUBLIMIT87]
				 ,[SUBLIMIT88]
				 ,[SUBLIMIT89]
				 ,[SUBDED21]
				 ,[SUBDED22]
				 ,[SUBDED23]
				 ,[SUBDED24]
				 ,[SUBDED25]
				 ,[SUBDED26]
				 ,[SUBDED27]
				 ,[SUBDED28]
				 ,[SUBDED29]
				 ,[SUBDED30]
				 ,[SUBDED31]
				 ,[SUBDED32]
				 ,[SUBDED33]
				 ,[SUBDED34]
				 ,[SUBDED35]
				 ,[SUBDED36]
				 ,[SUBDED37]
				 ,[SUBDED38]
				 ,[SUBDED39]
				 ,[SUBDED40]
				 ,[SUBDED41]
				 ,[SUBDED42]
				 ,[SUBDED43]
				 ,[SUBDED44]
				 ,[SUBDED45]
				 ,[SUBDED46]
				 ,[SUBDED47]
				 ,[SUBDED48]
				 , NON_RENEWABLE_INDICATOR
				 , STOP_LOSS_INDICATOR -- New Column added on 16-Jun-2015

				 , CEDENT_CARRIER -- New Columns added on 13-May-2016, Edwin I.
				 , SUBCREATEDBY
				 , DR_SUBRETRODATE
				 , SUBPRIORPOLICYNO
				 , CANCELLATION_METHOD
				 , WORKPLACE_HOTLINE
				 , FULL_SRVC_OR_CONTENT_ONLY
				 , ACC_NAME
				 , ACC_REGION
				 , ACC_BRANCH_OFFICE
				 , ACC_UNDERWRITER
				 , ACC_STATUS
				 , ACC_ULTIMATE_DISPOSITION
				 ,[SUBDED49]
				 ,[SUBDED50]
				 ,[SUBDED51]
				 ,[SUBDED52]
				 ,[SUBDED53]
				 ,[SUBDED54]
				 ,[SUBDED55]
				 ,[SUBDED56]
				 ,[SUBDED57]
				 ,[SUBDED58]
				 ,[SUBDED59]
				 ,[SUBDED60]
				 , TRIA_ACCEPTED
				 , DEREG
				 , SUBSIC
			         ,[SUBAUDITFREQUENCY]
  			         ,[SUBPREMAUDITAPPDATE]
			         ,[SUBPREMAUDITBROKERDATE]


          FROM      dbo.V_EDW_SUBMISSION_delta
        ) AS src
ON dest.subid = src.subid
    WHEN MATCHED
        THEN UPDATE
          SET       SUBID = src.SUBID,
                    SUBACCID = src.SUBACCID,
                    SUBPRODID = src.SUBPRODID,
                    SUBPRODCONID = src.SUBPRODCONID,
                    SUBSTATUS = src.SUBSTATUS,
                    SUBSTATUSREASON = src.SUBSTATUSREASON,
                    SUBSTATUSCOMMENTS = src.SUBSTATUSCOMMENTS,
                    SUBPOLICYNO = REPLACE(src.SUBPOLICYNO, ' ', ''),
                    SUBEFFDATE = src.SUBEFFDATE,
                    SUBEXPDATE = src.SUBEXPDATE,
                    PRODUCTCODE = src.PRODUCTCODE,
                    SUBPRODUCT = src.SUBPRODUCT,
                    SUBPRIMARYEXCESS = src.SUBPRIMARYEXCESS,
                    CARRIER_ABBREV = src.CARRIER_ABBREV,
                    SUBCARRIER = src.SUBCARRIER,
                    SUBPUBLIC = src.SUBPUBLIC,
                    SUBINDLIMIT = src.SUBINDLIMIT,
                    SUBAGGLIMIT = src.SUBAGGLIMIT,
                    SUBDED = src.SUBDED,
                    SUBATTACHPOINT = src.SUBATTACHPOINT,
                    SUBEXCESS_PRIMARYRETENTION = src.SUBEXCESS_PRIMARYRETENTION,
                    SUBPARTOFLIMIT = src.SUBPARTOFLIMIT,
                    SUBPREMIUM = src.SUBPREMIUM,
                    SUBCOMMRATE = src.SUBCOMMRATE,
                    SUBREINSURANCEONLY = src.SUBREINSURANCEONLY,
                    SUBRENEWALINDICATOR = src.SUBRENEWALINDICATOR,
                    SUBDEFENSEIVO = src.SUBDEFENSEIVO,
                    SUBTREATYALLOC = src.SUBTREATYALLOC,
                    SUBUNDFIRSTNAME = src.SUBUNDFIRSTNAME,
                    SUBUNDLASTNAME = src.SUBUNDLASTNAME,
                    SOURCE = src.SOURCE,
                    SUBPROGRAM = src.SUBPROGRAM,
                    TYPE_OF_ORG = src.TYPE_OF_ORG,
                    TYPE_OF_ORG_ID = src.TYPE_OF_ORG_ID,
                    A_SIDE_DIC = src.A_SIDE_DIC,
                    SUBADMITTED = src.SUBADMITTED,
                    ASPN = src.ASPN,
                    SUBCORECRAFT = src.SUBCORECRAFT,
                    SUBGOALGROUP = src.SUBGOALGROUP,
                    SUBPLANGROUP = src.SUBPLANGROUP,
                    SUBLINEOFBUSINESS = src.SUBLINEOFBUSINESS,
                    SUBLEADGROUP = src.SUBLEADGROUP,
                    SUBBUSINESSTYPE = src.SUBBUSINESSTYPE,
                    POLICYCOVERAGETYPECODE = src.POLICYCOVERAGETYPECODE,
                    BRANCHDESC = src.BRANCHDESC,
                    SUBAWLOB = src.SUBAWLOB,
                    SUBAWLOBCODE = src.SUBAWLOBCODE,
                    SUBAWPRODUCTLINE = src.SUBAWPRODUCTLINE,
                    SUBAWT2CODE = src.SUBAWT2CODE,
                    SUBEDWLOB = src.SUBEDWLOB,
                    SUBENTERDATE = src.SUBENTERDATE,
                    LASTUPDATEDATE = src.LASTUPDATEDATE,
                    SUBBOUNDDATE = src.SUBBOUNDDATE,
                    NTEE_DESC = src.NTEE_DESC,
                    GENIUSEXPIRINGPOLICYNUM = src.GENIUSEXPIRINGPOLICYNUM,
                    HAZARDGROUP = src.HAZARDGROUP,
                    INDUSTRYCLASS = src.INDUSTRYCLASS,
                    POLICYFORM = src.POLICYFORM,
                    SUBMARKETCAP = src.SUBMARKETCAP,
                    SUBTOTALASSETS = src.SUBTOTALASSETS,
                    SUBTOTALREVENUE = src.SUBTOTALREVENUE,
                    POLICY_HAS_SUBJECTIVITIES = src.POLICY_HAS_SUBJECTIVITIES,
                    SUBJECTIVITIES_FOLLOWUP_DATE = src.SUBJECTIVITIES_FOLLOWUP_DATE,
                    SUBNYFTZCLASS = src.SUBNYFTZCLASS,
                    SUBNYFTZCODE = src.SUBNYFTZCODE,
                    SURPLUS_LINES_CONTACT_NAME = src.SURPLUS_LINES_CONTACT_NAME,
                    SURPLUS_LINES_AGENCY_NAME = src.SURPLUS_LINES_AGENCY_NAME,
                    SURPLUS_LINES_ADDRESS_1 = src.SURPLUS_LINES_ADDRESS_1,
                    SURPLUS_LINES_ADDRESS_2 = src.SURPLUS_LINES_ADDRESS_2,
                    SURPLUS_LINES_CITY = src.SURPLUS_LINES_CITY,
                    SURPLUS_LINES_STATE = src.SURPLUS_LINES_STATE,
                    SURPLUS_LINES_ZIP_CODE = src.SURPLUS_LINES_ZIP_CODE,
                    SURPLUS_LINES_LICENSE_NUMBER = src.SURPLUS_LINES_LICENSE_NUMBER,
                    SURPLUS_LINES_NJ_TRX_NUMBER = src.SURPLUS_LINES_NJ_TRX_NUMBER,
                    SURPLUS_LINES_NH_EMP_ID_NUMBER = src.SURPLUS_LINES_NH_EMP_ID_NUMBER,
                    SUBPREMOPSATTACH = src.SUBPREMOPSATTACH,
                    SUBPREMOPSPRIMARYLIMIT = src.SUBPREMOPSPRIMARYLIMIT,
                    SUBPRODUCTSATTACH = src.SUBPRODUCTSATTACH,
                    SUBPRODUCTSPRIMARYLIMIT = src.SUBPRODUCTSPRIMARYLIMIT,
                    SUBAUTOATTACH = src.SUBAUTOATTACH,
                    SUBAUTOPRIMARYLIMIT = src.SUBAUTOPRIMARYLIMIT,
                    PERIL_FLOOD = src.PERIL_FLOOD,
                    PERIL_QUAKE = src.PERIL_QUAKE,
                    PERIL_TERRORISM = src.PERIL_TERRORISM,
                    PERIL_MB = src.PERIL_MB,
                    CONSTRUCTION = src.CONSTRUCTION,
                    SUBPOLLUTIONATTACH = src.SUBPOLLUTIONATTACH,
                    SUBPOLLUTIONPRIMARYLIMIT = src.SUBPOLLUTIONPRIMARYLIMIT,
                    SUBLIMIT37 = src.SUBLIMIT37,
                    SUBLIMIT38 = src.SUBLIMIT38,
                    SUBLIMIT39 = src.SUBLIMIT39,
                    SUBLIMIT40 = src.SUBLIMIT40,
                    SUBLIMIT41 = src.SUBLIMIT41,
                    SUBLIMIT42 = src.SUBLIMIT42,
                    SUBLIMIT43 = src.SUBLIMIT43,
                    SUBLIMIT44 = src.SUBLIMIT44,
                    SUBDED18 = src.SUBDED18,
                    SUBDED19 = src.SUBDED19,
                    SUBDED20 = src.SUBDED20,
                    FACULTATIVE_REINSURANCE = src.FACULTATIVE_REINSURANCE,
                    FACULTATIVE_REINSURANCE2 = src.FACULTATIVE_REINSURANCE2,
                    SUBPRODUCTIONSEGMENTID = src.SUBPRODUCTIONSEGMENTID,
                    SUBPRODUCTIONSEGMENTDESC = src.SUBPRODUCTIONSEGMENTDESC,
                    REINSDESIGNATIONCODE1 = src.REINSDESIGNATIONCODE1,
                    REINSDESIGNATIONCODE2 = src.REINSDESIGNATIONCODE2,
                    SUBLIMIT1 = src.SUBLIMIT1,
                    SUBLIMIT2 = src.SUBLIMIT2,
                    SUBLIMIT3 = src.SUBLIMIT3,
                    SUBLIMIT4 = src.SUBLIMIT4,
                    SUBLIMIT5 = src.SUBLIMIT5,
                    SUBLIMIT6 = src.SUBLIMIT6,
                    SUBLIMIT7 = src.SUBLIMIT7,
                    SUBLIMIT8 = src.SUBLIMIT8,
                    SUBLIMIT9 = src.SUBLIMIT9,
                    SUBLIMIT10 = src.SUBLIMIT10,
                    SUBLIMIT11 = src.SUBLIMIT11,
                    SUBLIMIT12 = src.SUBLIMIT12,
                    SUBLIMIT13 = src.SUBLIMIT13,
                    SUBLIMIT14 = src.SUBLIMIT14,
                    SUBLIMIT15 = src.SUBLIMIT15,
                    SUBLIMIT16 = src.SUBLIMIT16,
                    SUBLIMIT17 = src.SUBLIMIT17,
                    SUBLIMIT18 = src.SUBLIMIT18,
                    SUBLIMIT19 = src.SUBLIMIT19,
                    SUBLIMIT20 = src.SUBLIMIT20,
                    SUBLIMIT21 = src.SUBLIMIT21,
                    SUBLIMIT22 = src.SUBLIMIT22,
                    SUBLIMIT23 = src.SUBLIMIT23,
                    SUBLIMIT24 = src.SUBLIMIT24,
                    SUBLIMIT25 = src.SUBLIMIT25,
                    SUBLIMIT26 = src.SUBLIMIT26,
                    SUBLIMIT27 = src.SUBLIMIT27,
                    SUBLIMIT28 = src.SUBLIMIT28,
                    SUBLIMIT29 = src.SUBLIMIT29,
                    SUBLIMIT30 = src.SUBLIMIT30,
                    SUBLIMIT31 = src.SUBLIMIT31,
                    SUBLIMIT32 = src.SUBLIMIT32,
                    SUBLIMIT33 = src.SUBLIMIT33,
                    SUBLIMIT34 = src.SUBLIMIT34,
                    SUBLIMIT35 = src.SUBLIMIT35,
                    SUBLIMIT36 = src.SUBLIMIT36,
                    SUBDED1 = src.SUBDED1,
                    SUBDED2 = src.SUBDED2,
                    SUBDED3 = src.SUBDED3,
                    SUBDED4 = src.SUBDED4,
                    SUBDED5 = src.SUBDED5,
                    SUBDED6 = src.SUBDED6,
                    SUBDED7 = src.SUBDED7,
                    SUBDED8 = src.SUBDED8,
                    SUBDED9 = src.SUBDED9,
                    SUBDED10 = src.SUBDED10,
                    SUBDED11 = src.SUBDED11,
                    SUBDED12 = src.SUBDED12,
                    SUBDED13 = src.SUBDED13,
                    SUBDED14 = src.SUBDED14,
                    SUBDED15 = src.SUBDED15,
                    SUBDED16 = src.SUBDED16,
                    SUBDED17 = src.SUBDED17,
                    MIN_QUOTED_PREMIUM = src.MIN_QUOTED_PREMIUM,
                    PROOF_ISSUANCE_DATE = src.PROOF_ISSUANCE_DATE,
                    ISSUANCE_DATE = src.ISSUANCE_DATE,
                    MIDTERM_ISSUANCE_DATE = src.MIDTERM_ISSUANCE_DATE,
                    ISSUE_COMMENT = src.ISSUE_COMMENT,
                    SUBJECTIVITY_ALL_COMPLETE = src.SUBJECTIVITY_ALL_COMPLETE,
                    EMAIL_DATE_BROKER = src.EMAIL_DATE_BROKER,
                    NOTES_DUE_DATE = src.NOTES_DUE_DATE,
                    NOTES_COMPLETED_SENT_DATE = src.NOTES_COMPLETED_SENT_DATE,
                    ACCOUNTCOORDINATOR = src.ACCOUNTCOORDINATOR,
                    PUC_CODE = src.PUC_CODE,
                    PUC_DESC = src.PUC_DESC,
                    SUBENROLLEESNO = src.SUBENROLLEESNO,
                    EXP_DATE_GEN_WARRANTIES = src.EXP_DATE_GEN_WARRANTIES,
                    SHARP_ACCOUNT = src.SHARP_ACCOUNT,
                    SUBQUOTASHARE = src.SUBQUOTASHARE,
                    SUBLAYERPCT = src.SUBLAYERPCT,
                    AUDITABLE_POLICY = src.AUDITABLE_POLICY,
                    RPG_ACCOUNT = src.RPG_ACCOUNT,
                    ORIGINAL_CURRENCY_CODE = src.ORIGINAL_CURRENCY_CODE,
                    EXCHANGE_RATE = src.EXCHANGE_RATE,
                    NEW_BUSINESS_RUNOFF = src.NEW_BUSINESS_RUNOFF,
                    STATUSID = src.STATUSID,
                    SUBUNDERWRITERID = src.SUBUNDERWRITERID,
                    SUBCANCELLATIONDATE = src.SUBCANCELLATIONDATE,
                    CATEGORY_ONTARIO = src.CATEGORY_ONTARIO,
                    INDUSTRY_CLASS_ONTARIO = src.INDUSTRY_CLASS_ONTARIO,
                    INDUSTRY_CLASS_CODE_ONTARIO = src.INDUSTRY_CLASS_CODE_ONTARIO,
                    INDUSTRY_STD_EXP_TYPE_ONTARIO = src.INDUSTRY_STD_EXP_TYPE_ONTARIO,
                    EXPOSURE_UNITS_ONTARIO = src.EXPOSURE_UNITS_ONTARIO,
                    STACKED = src.STACKED,
                    STACKED_OVER_SUBID = src.STACKED_OVER_SUBID,
                    MIN_EARN = src.MIN_EARN,
                    MIN_EARN_PCT = src.MIN_EARN_PCT,
                    EARN_FULLY_AT_INCEPTION = src.EARN_FULLY_AT_INCEPTION,


					-- 73 New Columns 04/27/2015
					SUBLIMIT45 = src.SUBLIMIT45,
					SUBLIMIT46 = src.SUBLIMIT46,
					SUBLIMIT47 = src.SUBLIMIT47,
					SUBLIMIT48 = src.SUBLIMIT48,
					SUBLIMIT49 = src.SUBLIMIT49,
					SUBLIMIT50 = src.SUBLIMIT50,
					SUBLIMIT51 = src.SUBLIMIT51,
					SUBLIMIT52 = src.SUBLIMIT52,
					SUBLIMIT53 = src.SUBLIMIT53,
					SUBLIMIT54 = src.SUBLIMIT54,
					SUBLIMIT55 = src.SUBLIMIT55,
					SUBLIMIT56 = src.SUBLIMIT56,
					SUBLIMIT57 = src.SUBLIMIT57,
					SUBLIMIT58 = src.SUBLIMIT58,
					SUBLIMIT59 = src.SUBLIMIT59,
					SUBLIMIT60 = src.SUBLIMIT60,
					SUBLIMIT61 = src.SUBLIMIT61,
					SUBLIMIT62 = src.SUBLIMIT62,
					SUBLIMIT63 = src.SUBLIMIT63,
					SUBLIMIT64 = src.SUBLIMIT64,
					SUBLIMIT65 = src.SUBLIMIT65,
					SUBLIMIT66 = src.SUBLIMIT66,
					SUBLIMIT67 = src.SUBLIMIT67,
					SUBLIMIT68 = src.SUBLIMIT68,
					SUBLIMIT69 = src.SUBLIMIT69,
					SUBLIMIT70 = src.SUBLIMIT70,
					SUBLIMIT71 = src.SUBLIMIT71,
					SUBLIMIT72 = src.SUBLIMIT72,
					SUBLIMIT73 = src.SUBLIMIT73,
					SUBLIMIT74 = src.SUBLIMIT74,
					SUBLIMIT75 = src.SUBLIMIT75,
					SUBLIMIT76 = src.SUBLIMIT76,
					SUBLIMIT77 = src.SUBLIMIT77,
					SUBLIMIT78 = src.SUBLIMIT78,
					SUBLIMIT79 = src.SUBLIMIT79,
					SUBLIMIT80 = src.SUBLIMIT80,
					SUBLIMIT81 = src.SUBLIMIT81,
					SUBLIMIT82 = src.SUBLIMIT82,
					SUBLIMIT83 = src.SUBLIMIT83,
					SUBLIMIT84 = src.SUBLIMIT84,
					SUBLIMIT85 = src.SUBLIMIT85,
					SUBLIMIT86 = src.SUBLIMIT86,
					SUBLIMIT87 = src.SUBLIMIT87,
					SUBLIMIT88 = src.SUBLIMIT88,
					SUBLIMIT89 = src.SUBLIMIT89,
					SUBDED21 = src.SUBDED21,
					SUBDED22 = src.SUBDED22,
					SUBDED23 = src.SUBDED23,
					SUBDED24 = src.SUBDED24,
					SUBDED25 = src.SUBDED25,
					SUBDED26 = src.SUBDED26,
					SUBDED27 = src.SUBDED27,
					SUBDED28 = src.SUBDED28,
					SUBDED29 = src.SUBDED29,
					SUBDED30 = src.SUBDED30,
					SUBDED31 = src.SUBDED31,
					SUBDED32 = src.SUBDED32,
					SUBDED33 = src.SUBDED33,
					SUBDED34 = src.SUBDED34,
					SUBDED35 = src.SUBDED35,
					SUBDED36 = src.SUBDED36,
					SUBDED37 = src.SUBDED37,
					SUBDED38 = src.SUBDED38,
					SUBDED39 = src.SUBDED39,
					SUBDED40 = src.SUBDED40,
					SUBDED41 = src.SUBDED41,
					SUBDED42 = src.SUBDED42,
					SUBDED43 = src.SUBDED43,
					SUBDED44 = src.SUBDED44,
					SUBDED45 = src.SUBDED45,
					SUBDED46 = src.SUBDED46,
					SUBDED47 = src.SUBDED47,
					SUBDED48 = src.SUBDED48,
					NON_RENEWABLE_INDICATOR = src.NON_RENEWABLE_INDICATOR,
					STOP_LOSS_INDICATOR = src.STOP_LOSS_INDICATOR,
					CEDENT_CARRIER = src.CEDENT_CARRIER,
					SUBCREATEDBY = src.SUBCREATEDBY,
					DR_SUBRETRODATE = src.DR_SUBRETRODATE,
					SUBPRIORPOLICYNO = src.SUBPRIORPOLICYNO,
					CANCELLATION_METHOD = src.CANCELLATION_METHOD,
					WORKPLACE_HOTLINE = src.WORKPLACE_HOTLINE,
					FULL_SRVC_OR_CONTENT_ONLY = src.FULL_SRVC_OR_CONTENT_ONLY,
					ACC_NAME = src.ACC_NAME,
					ACC_REGION = src.ACC_REGION,
					ACC_BRANCH_OFFICE = src.ACC_BRANCH_OFFICE,
					ACC_UNDERWRITER = src.ACC_UNDERWRITER,
					ACC_STATUS = src.ACC_STATUS,
					ACC_ULTIMATE_DISPOSITION = src.ACC_ULTIMATE_DISPOSITION,
					SUBDED49 = src.SUBDED49,
					SUBDED50 = src.SUBDED50,
					SUBDED51 = src.SUBDED51,
					SUBDED52 = src.SUBDED52,
					SUBDED53 = src.SUBDED53,
					SUBDED54 = src.SUBDED54,
					SUBDED55 = src.SUBDED55,
					SUBDED56 = src.SUBDED56,
					SUBDED57 = src.SUBDED57,
					SUBDED58 = src.SUBDED58,
					SUBDED59 = src.SUBDED59,
					SUBDED60 = src.SUBDED60,
					TRIA_ACCEPTED = src.TRIA_ACCEPTED,
					DEREG = src.DEREG,
					SUBSIC = src.SUBSIC,
		  		        SUBAUDITFREQUENCY = src.SUBAUDITFREQUENCY,
	  				SUBPREMAUDITAPPDATE = src.SUBPREMAUDITAPPDATE,
	  				SUBPREMAUDITBROKERDATE = src.SUBPREMAUDITBROKERDATE

    WHEN NOT MATCHED BY TARGET
        THEN INSERT (
                      SUBID,
                      SUBACCID,
                      SUBPRODID,
                      SUBPRODCONID,
                      SUBSTATUS,
                      SUBSTATUSREASON,
                      SUBSTATUSCOMMENTS,
                      SUBPOLICYNO,
                      SUBEFFDATE,
                      SUBEXPDATE,
                      PRODUCTCODE,
                      SUBPRODUCT,
                      SUBPRIMARYEXCESS,
                      CARRIER_ABBREV,
                      SUBCARRIER,
                      SUBPUBLIC,
                      SUBINDLIMIT,
                      SUBAGGLIMIT,
                      SUBDED,
                      SUBATTACHPOINT,
                      SUBEXCESS_PRIMARYRETENTION,
                      SUBPARTOFLIMIT,
                      SUBPREMIUM,
                      SUBCOMMRATE,
                      SUBREINSURANCEONLY,
                      SUBRENEWALINDICATOR,
                      SUBDEFENSEIVO,
                      SUBTREATYALLOC,
                      SUBUNDFIRSTNAME,
                      SUBUNDLASTNAME,
                      SOURCE,
                      SUBPROGRAM,
                      TYPE_OF_ORG,
                      TYPE_OF_ORG_ID,
                      A_SIDE_DIC,
                      SUBADMITTED,
                      ASPN,
                      SUBCORECRAFT,
                      SUBGOALGROUP,
                      SUBPLANGROUP,
                      SUBLINEOFBUSINESS,
                      SUBLEADGROUP,
                      SUBBUSINESSTYPE,
                      POLICYCOVERAGETYPECODE,
                      BRANCHDESC,
                      SUBAWLOB,
                      SUBAWLOBCODE,
                      SUBAWPRODUCTLINE,
                      SUBAWT2CODE,
                      SUBEDWLOB,
                      SUBENTERDATE,
                      LASTUPDATEDATE,
                      SUBBOUNDDATE,
                      NTEE_DESC,
                      GENIUSEXPIRINGPOLICYNUM,
                      HAZARDGROUP,
                      INDUSTRYCLASS,
                      POLICYFORM,
                      SUBMARKETCAP,
                      SUBTOTALASSETS,
                      SUBTOTALREVENUE,
                      POLICY_HAS_SUBJECTIVITIES,
                      SUBJECTIVITIES_FOLLOWUP_DATE,
                      SUBNYFTZCLASS,
                      SUBNYFTZCODE,
                      SURPLUS_LINES_CONTACT_NAME,
                      SURPLUS_LINES_AGENCY_NAME,
                      SURPLUS_LINES_ADDRESS_1,
                      SURPLUS_LINES_ADDRESS_2,
                      SURPLUS_LINES_CITY,
                      SURPLUS_LINES_STATE,
                      SURPLUS_LINES_ZIP_CODE,
                      SURPLUS_LINES_LICENSE_NUMBER,
                      SURPLUS_LINES_NJ_TRX_NUMBER,
                      SURPLUS_LINES_NH_EMP_ID_NUMBER,
                      SUBPREMOPSATTACH,
                      SUBPREMOPSPRIMARYLIMIT,
                      SUBPRODUCTSATTACH,
                      SUBPRODUCTSPRIMARYLIMIT,
                      SUBAUTOATTACH,
                      SUBAUTOPRIMARYLIMIT,
                      PERIL_FLOOD,
                      PERIL_QUAKE,
                      PERIL_TERRORISM,
                      PERIL_MB,
                      CONSTRUCTION,
                      SUBPOLLUTIONATTACH,
                      SUBPOLLUTIONPRIMARYLIMIT,
                      SUBLIMIT37,
                      SUBLIMIT38,
                      SUBLIMIT39,
                      SUBLIMIT40,
                      SUBLIMIT41,
                      SUBLIMIT42,
                      SUBLIMIT43,
                      SUBLIMIT44,
                      SUBDED18,
                      SUBDED19,
                      SUBDED20,
                      FACULTATIVE_REINSURANCE,
                      FACULTATIVE_REINSURANCE2,
                      SUBPRODUCTIONSEGMENTID,
                      SUBPRODUCTIONSEGMENTDESC,
                      REINSDESIGNATIONCODE1,
                      REINSDESIGNATIONCODE2,
                      SUBLIMIT1,
                      SUBLIMIT2,
                      SUBLIMIT3,
                      SUBLIMIT4,
                      SUBLIMIT5,
                      SUBLIMIT6,
                      SUBLIMIT7,
                      SUBLIMIT8,
                      SUBLIMIT9,
                      SUBLIMIT10,
                      SUBLIMIT11,
                      SUBLIMIT12,
                      SUBLIMIT13,
                      SUBLIMIT14,
                      SUBLIMIT15,
                      SUBLIMIT16,
                      SUBLIMIT17,
                      SUBLIMIT18,
                      SUBLIMIT19,
                      SUBLIMIT20,
                      SUBLIMIT21,
                      SUBLIMIT22,
                      SUBLIMIT23,
                      SUBLIMIT24,
                      SUBLIMIT25,
                      SUBLIMIT26,
                      SUBLIMIT27,
                      SUBLIMIT28,
                      SUBLIMIT29,
                      SUBLIMIT30,
                      SUBLIMIT31,
                      SUBLIMIT32,
                      SUBLIMIT33,
                      SUBLIMIT34,
                      SUBLIMIT35,
                      SUBLIMIT36,
                      SUBDED1,
                      SUBDED2,
                      SUBDED3,
                      SUBDED4,
                      SUBDED5,
                      SUBDED6,
                      SUBDED7,
                      SUBDED8,
                      SUBDED9,
                      SUBDED10,
                      SUBDED11,
                      SUBDED12,
                      SUBDED13,
                      SUBDED14,
                      SUBDED15,
                      SUBDED16,
                      SUBDED17,
                      MIN_QUOTED_PREMIUM,
                      PROOF_ISSUANCE_DATE,
                      ISSUANCE_DATE,
                      MIDTERM_ISSUANCE_DATE,
                      ISSUE_COMMENT,
                      SUBJECTIVITY_ALL_COMPLETE,
                      EMAIL_DATE_BROKER,
                      NOTES_DUE_DATE,
                      NOTES_COMPLETED_SENT_DATE,
                      ACCOUNTCOORDINATOR,
                      PUC_CODE,
                      PUC_DESC,
                      SUBENROLLEESNO,
                      EXP_DATE_GEN_WARRANTIES,
                      SHARP_ACCOUNT,
                      SUBQUOTASHARE,
                      SUBLAYERPCT,
                      AUDITABLE_POLICY,
                      RPG_ACCOUNT,
                      ORIGINAL_CURRENCY_CODE,
                      EXCHANGE_RATE,
                      NEW_BUSINESS_RUNOFF,
                      STATUSID,
                      SUBUNDERWRITERID,
                      SUBCANCELLATIONDATE,
                      CATEGORY_ONTARIO,
                      INDUSTRY_CLASS_ONTARIO,
                      INDUSTRY_CLASS_CODE_ONTARIO,
                      INDUSTRY_STD_EXP_TYPE_ONTARIO,
                      EXPOSURE_UNITS_ONTARIO,
                      STACKED,
                      STACKED_OVER_SUBID,
                      MIN_EARN,
                      MIN_EARN_PCT,
                      EARN_FULLY_AT_INCEPTION,

					  -- 73 NEW COLUMNS ADDED -- 04/27/2015
					  SUBLIMIT45,
					  SUBLIMIT46,
					  SUBLIMIT47,
					  SUBLIMIT48,
					  SUBLIMIT49,
					  SUBLIMIT50,
					  SUBLIMIT51,
					  SUBLIMIT52,
					  SUBLIMIT53,
					  SUBLIMIT54,
					  SUBLIMIT55,
					  SUBLIMIT56,
					  SUBLIMIT57,
					  SUBLIMIT58,
					  SUBLIMIT59,
					  SUBLIMIT60,
					  SUBLIMIT61,
					  SUBLIMIT62,
					  SUBLIMIT63,
					  SUBLIMIT64,
					  SUBLIMIT65,
					  SUBLIMIT66,
					  SUBLIMIT67,
					  SUBLIMIT68,
					  SUBLIMIT69,
					  SUBLIMIT70,
					  SUBLIMIT71,
					  SUBLIMIT72,
					  SUBLIMIT73,
					  SUBLIMIT74,
					  SUBLIMIT75,
					  SUBLIMIT76,
					  SUBLIMIT77,
					  SUBLIMIT78,
					  SUBLIMIT79,
					  SUBLIMIT80,
					  SUBLIMIT81,
					  SUBLIMIT82,
					  SUBLIMIT83,
					  SUBLIMIT84,
					  SUBLIMIT85,
					  SUBLIMIT86,
					  SUBLIMIT87,
					  SUBLIMIT88,
					  SUBLIMIT89,
					  SUBDED21,
					  SUBDED22,
					  SUBDED23,
					  SUBDED24,
					  SUBDED25,
					  SUBDED26,
					  SUBDED27,
					  SUBDED28,
					  SUBDED29,
					  SUBDED30,
					  SUBDED31,
					  SUBDED32,
					  SUBDED33,
					  SUBDED34,
					  SUBDED35,
					  SUBDED36,
					  SUBDED37,
					  SUBDED38,
					  SUBDED39,
					  SUBDED40,
					  SUBDED41,
					  SUBDED42,
					  SUBDED43,
					  SUBDED44,
					  SUBDED45,
					  SUBDED46,
					  SUBDED47,
					  SUBDED48,
					  NON_RENEWABLE_INDICATOR,
					  STOP_LOSS_INDICATOR,
					  CEDENT_CARRIER,
					  SUBCREATEDBY,
					  DR_SUBRETRODATE,
					  SUBPRIORPOLICYNO,
					  CANCELLATION_METHOD,
					  WORKPLACE_HOTLINE,
					  FULL_SRVC_OR_CONTENT_ONLY,
					  ACC_NAME,
					  ACC_REGION,
					  ACC_BRANCH_OFFICE,
					  ACC_UNDERWRITER,
					  ACC_STATUS,
					  ACC_ULTIMATE_DISPOSITION,
					  SUBDED49,
					  SUBDED50,
					  SUBDED51,
					  SUBDED52,
					  SUBDED53,
					  SUBDED54,
					  SUBDED55,
					  SUBDED56,
					  SUBDED57,
					  SUBDED58,
					  SUBDED59,
					  SUBDED60,
					  TRIA_ACCEPTED,
					  DEREG,
					  SUBSIC,
					  SUBAUDITFREQUENCY,
					  SUBPREMAUDITAPPDATE,
					  SUBPREMAUDITBROKERDATE

                    )
          VALUES    ( src.SUBID,
                      src.SUBACCID,
                      src.SUBPRODID,
                      src.SUBPRODCONID,
                      src.SUBSTATUS,
                      src.SUBSTATUSREASON,
                      src.SUBSTATUSCOMMENTS,
                      REPLACE(src.SUBPOLICYNO, ' ', ''),
                      src.SUBEFFDATE,
                      src.SUBEXPDATE,
                      src.PRODUCTCODE,
                      src.SUBPRODUCT,
                      src.SUBPRIMARYEXCESS,
                      src.CARRIER_ABBREV,
                      src.SUBCARRIER,
                      src.SUBPUBLIC,
                      src.SUBINDLIMIT,
                      src.SUBAGGLIMIT,
                      src.SUBDED,
                      src.SUBATTACHPOINT,
                      src.SUBEXCESS_PRIMARYRETENTION,
                      src.SUBPARTOFLIMIT,
                      src.SUBPREMIUM,
                      src.SUBCOMMRATE,
                      src.SUBREINSURANCEONLY,
                      src.SUBRENEWALINDICATOR,
                      src.SUBDEFENSEIVO,
                      src.SUBTREATYALLOC,
                      src.SUBUNDFIRSTNAME,
                      src.SUBUNDLASTNAME,
                      src.SOURCE,
                      src.SUBPROGRAM,
                      src.TYPE_OF_ORG,
                      src.TYPE_OF_ORG_ID,
                      src.A_SIDE_DIC,
                      src.SUBADMITTED,
                      src.ASPN,
                      src.SUBCORECRAFT,
                      src.SUBGOALGROUP,
                      src.SUBPLANGROUP,
                      src.SUBLINEOFBUSINESS,
                      src.SUBLEADGROUP,
                      src.SUBBUSINESSTYPE,
                      src.POLICYCOVERAGETYPECODE,
                      src.BRANCHDESC,
                      src.SUBAWLOB,
                      src.SUBAWLOBCODE,
                      src.SUBAWPRODUCTLINE,
                      src.SUBAWT2CODE,
                      src.SUBEDWLOB,
                      src.SUBENTERDATE,
                      src.LASTUPDATEDATE,
                      src.SUBBOUNDDATE,
                      src.NTEE_DESC,
                      src.GENIUSEXPIRINGPOLICYNUM,
                      src.HAZARDGROUP,
                      src.INDUSTRYCLASS,
                      src.POLICYFORM,
                      src.SUBMARKETCAP,
                      src.SUBTOTALASSETS,
                      src.SUBTOTALREVENUE,
                      src.POLICY_HAS_SUBJECTIVITIES,
                      src.SUBJECTIVITIES_FOLLOWUP_DATE,
                      src.SUBNYFTZCLASS,
                      src.SUBNYFTZCODE,
                      src.SURPLUS_LINES_CONTACT_NAME,
                      src.SURPLUS_LINES_AGENCY_NAME,
                      src.SURPLUS_LINES_ADDRESS_1,
                      src.SURPLUS_LINES_ADDRESS_2,
                      src.SURPLUS_LINES_CITY,
                      src.SURPLUS_LINES_STATE,
                      src.SURPLUS_LINES_ZIP_CODE,
                      src.SURPLUS_LINES_LICENSE_NUMBER,
                      src.SURPLUS_LINES_NJ_TRX_NUMBER,
                      src.SURPLUS_LINES_NH_EMP_ID_NUMBER,
                      src.SUBPREMOPSATTACH,
                      src.SUBPREMOPSPRIMARYLIMIT,
                      src.SUBPRODUCTSATTACH,
                      src.SUBPRODUCTSPRIMARYLIMIT,
                      src.SUBAUTOATTACH,
                      src.SUBAUTOPRIMARYLIMIT,
                      src.PERIL_FLOOD,
                      src.PERIL_QUAKE,
                      src.PERIL_TERRORISM,
                      src.PERIL_MB,
                      src.CONSTRUCTION,
                      src.SUBPOLLUTIONATTACH,
                      src.SUBPOLLUTIONPRIMARYLIMIT,
                      src.SUBLIMIT37,
                      src.SUBLIMIT38,
                      src.SUBLIMIT39,
                      src.SUBLIMIT40,
                      src.SUBLIMIT41,
                      src.SUBLIMIT42,
                      src.SUBLIMIT43,
                      src.SUBLIMIT44,
                      src.SUBDED18,
                      src.SUBDED19,
                      src.SUBDED20,
                      src.FACULTATIVE_REINSURANCE,
                      src.FACULTATIVE_REINSURANCE2,
                      src.SUBPRODUCTIONSEGMENTID,
                      src.SUBPRODUCTIONSEGMENTDESC,
                      src.REINSDESIGNATIONCODE1,
                      src.REINSDESIGNATIONCODE2,
                      src.SUBLIMIT1,
                      src.SUBLIMIT2,
                      src.SUBLIMIT3,
                      src.SUBLIMIT4,
                      src.SUBLIMIT5,
                      src.SUBLIMIT6,
                      src.SUBLIMIT7,
                      src.SUBLIMIT8,
                      src.SUBLIMIT9,
                      src.SUBLIMIT10,
                      src.SUBLIMIT11,
                      src.SUBLIMIT12,
                      src.SUBLIMIT13,
                      src.SUBLIMIT14,
                      src.SUBLIMIT15,
                      src.SUBLIMIT16,
                      src.SUBLIMIT17,
                      src.SUBLIMIT18,
                      src.SUBLIMIT19,
                      src.SUBLIMIT20,
                      src.SUBLIMIT21,
                      src.SUBLIMIT22,
                      src.SUBLIMIT23,
                      src.SUBLIMIT24,
                      src.SUBLIMIT25,
                      src.SUBLIMIT26,
                      src.SUBLIMIT27,
                      src.SUBLIMIT28,
                      src.SUBLIMIT29,
                      src.SUBLIMIT30,
                      src.SUBLIMIT31,
                      src.SUBLIMIT32,
                      src.SUBLIMIT33,
                      src.SUBLIMIT34,
                      src.SUBLIMIT35,
                      src.SUBLIMIT36,
                      src.SUBDED1,
                      src.SUBDED2,
                      src.SUBDED3,
                      src.SUBDED4,
                      src.SUBDED5,
                      src.SUBDED6,
                      src.SUBDED7,
                      src.SUBDED8,
                      src.SUBDED9,
                      src.SUBDED10,
                      src.SUBDED11,
                      src.SUBDED12,
                      src.SUBDED13,
                      src.SUBDED14,
                      src.SUBDED15,
                      src.SUBDED16,
                      src.SUBDED17,
                      src.MIN_QUOTED_PREMIUM,
                      src.PROOF_ISSUANCE_DATE,
                      src.ISSUANCE_DATE,
                      src.MIDTERM_ISSUANCE_DATE,
                      src.ISSUE_COMMENT,
                      src.SUBJECTIVITY_ALL_COMPLETE,
                      src.EMAIL_DATE_BROKER,
                      src.NOTES_DUE_DATE,
                      src.NOTES_COMPLETED_SENT_DATE,
                      src.ACCOUNTCOORDINATOR,
                      src.PUC_CODE,
                      src.PUC_DESC,
                      src.SUBENROLLEESNO,
                      src.EXP_DATE_GEN_WARRANTIES,
                      src.SHARP_ACCOUNT,
                      src.SUBQUOTASHARE,
                      src.SUBLAYERPCT,
                      src.AUDITABLE_POLICY,
                      src.RPG_ACCOUNT,
                      src.ORIGINAL_CURRENCY_CODE,
                      src.EXCHANGE_RATE,
                      src.NEW_BUSINESS_RUNOFF,
                      src.STATUSID,
                      src.SUBUNDERWRITERID,
                      src.SUBCANCELLATIONDATE,
                      src.CATEGORY_ONTARIO,
                      src.INDUSTRY_CLASS_ONTARIO,
                      src.INDUSTRY_CLASS_CODE_ONTARIO,
                      src.INDUSTRY_STD_EXP_TYPE_ONTARIO,
                      src.EXPOSURE_UNITS_ONTARIO,
					  src.STACKED,
                      src.STACKED_OVER_SUBID,
                      src.MIN_EARN,
					  src.MIN_EARN_PCT,
					  src.EARN_FULLY_AT_INCEPTION,

					  -- 73 NEW COLUMNS ADDED
					    src.SUBLIMIT45,
						src.SUBLIMIT46,
						src.SUBLIMIT47,
						src.SUBLIMIT48,
						src.SUBLIMIT49,
						src.SUBLIMIT50,
						src.SUBLIMIT51,
						src.SUBLIMIT52,
						src.SUBLIMIT53,
						src.SUBLIMIT54,
						src.SUBLIMIT55,
						src.SUBLIMIT56,
						src.SUBLIMIT57,
						src.SUBLIMIT58,
						src.SUBLIMIT59,
						src.SUBLIMIT60,
						src.SUBLIMIT61,
						src.SUBLIMIT62,
						src.SUBLIMIT63,
						src.SUBLIMIT64,
						src.SUBLIMIT65,
						src.SUBLIMIT66,
						src.SUBLIMIT67,
						src.SUBLIMIT68,
						src.SUBLIMIT69,
						src.SUBLIMIT70,
						src.SUBLIMIT71,
						src.SUBLIMIT72,
						src.SUBLIMIT73,
						src.SUBLIMIT74,
						src.SUBLIMIT75,
						src.SUBLIMIT76,
						src.SUBLIMIT77,
						src.SUBLIMIT78,
						src.SUBLIMIT79,
						src.SUBLIMIT80,
						src.SUBLIMIT81,
						src.SUBLIMIT82,
						src.SUBLIMIT83,
						src.SUBLIMIT84,
						src.SUBLIMIT85,
						src.SUBLIMIT86,
						src.SUBLIMIT87,
						src.SUBLIMIT88,
						src.SUBLIMIT89,
						src.SUBDED21,
						src.SUBDED22,
						src.SUBDED23,
						src.SUBDED24,
						src.SUBDED25,
						src.SUBDED26,
						src.SUBDED27,
						src.SUBDED28,
						src.SUBDED29,
						src.SUBDED30,
						src.SUBDED31,
						src.SUBDED32,
						src.SUBDED33,
						src.SUBDED34,
						src.SUBDED35,
						src.SUBDED36,
						src.SUBDED37,
						src.SUBDED38,
						src.SUBDED39,
						src.SUBDED40,
						src.SUBDED41,
						src.SUBDED42,
						src.SUBDED43,
						src.SUBDED44,
						src.SUBDED45,
						src.SUBDED46,
						src.SUBDED47,
						src.SUBDED48,
						src.NON_RENEWABLE_INDICATOR,
						src.STOP_LOSS_INDICATOR,
						src.CEDENT_CARRIER,
					    src.SUBCREATEDBY,
						src.DR_SUBRETRODATE,
						src.SUBPRIORPOLICYNO,
						src.CANCELLATION_METHOD,
						src.WORKPLACE_HOTLINE,
						src.FULL_SRVC_OR_CONTENT_ONLY,
						src.ACC_NAME,
						src.ACC_REGION,
						src.ACC_BRANCH_OFFICE,
						src.ACC_UNDERWRITER,
						src.ACC_STATUS,
						src.ACC_ULTIMATE_DISPOSITION,
						src.SUBDED49,
						src.SUBDED50,
						src.SUBDED51,
						src.SUBDED52,
						src.SUBDED53,
						src.SUBDED54,
						src.SUBDED55,
						src.SUBDED56,
						src.SUBDED57,
						src.SUBDED58,
						src.SUBDED59,
						src.SUBDED60,
						src.TRIA_ACCEPTED,
						src.DEREG,
						src.SUBSIC,
		  		        	src.SUBAUDITFREQUENCY,
	  					src.SUBPREMAUDITAPPDATE,
	  					src.SUBPREMAUDITBROKERDATE

                    );

	UPDATE SRC_DRW_DB.dbo.V_EDW_SUBMISSION_FULL_WITH_CDC
		set CARRIER_ABBREV = 'DSI',SUBCARRIER = 'Darwin Select Insurance Company'
		where CARRIER_ABBREV = 'AWSLIC'

	UPDATE SRC_DRW_DB.dbo.V_EDW_SUBMISSION_FULL_WITH_CDC
		set CARRIER_ABBREV = 'DNA',SUBCARRIER = 'Darwin National Assurance Company'
		where CARRIER_ABBREV = 'AWSIC'

-- TRANSACTIONS TABLE UPDATE

 MERGE SRC_DRW_DB.dbo.V_EDW_TRANSACTIONS_FULL_WITH_CDC AS dest
    USING
        ( SELECT    DARWIN_TRX_ID,
                    PRODUCTCODE,
                    COVERAGE,
                    FINANCIAL_PRODUCT_GRP,
                    PREMAMT,
                    SURCHARGEAMT,
                    COMMAMT,
                    MISCFEEAMT,
                    TAXAMT,
                    PATIENTCOMPAMT,
                    HANDLINGFEEAMT,
                    POLICY_TRX_EFF_DATE,
                    POLICY_TRX_TYPE,
                    POLICY_EFF_DATE,
                    POLICY_EXP_DATE,
                    POLICY_TRX_PROCESS_DATE,
                    POLICY_PRODUCT,
                    CARRIER_ABBREV,
                    POLICY_CARRIER,
                    BRANCHDESC,
                    POLICY_NUMBER,
                    POLICY_ACCOUNT_NUMBER,
                    POLICY_ACCOUNT_STATE,
                    POLICY_PRODUCER_NUMBER,
                    POLICY_SUBID,
                    POLICY_TRX_BOOKING_DATE,
                    POLICY_EARNINGS_END_DATE,
                    EARNEDPREMAMT,
                    EARNEDCOMMAMT,
                    EARNEDPREMENDLASTMO,
                    EARNEDCOMMENDLASTMO,
                    ASLOB,
                    AWLOBCODE,
                    EDWLOBCODE,
                    RESERVEMAPPINGKEY,
                    RESERVEGROUP,
                    PLAN_GROUP,
                    GOAL_PRODUCT_GRP,
                    LINE_OF_BUSINESS,
                    ASSUMEDBUSINESS,
                    v_type_of_org_id,
                    TRXBRANCHBUCODE,
                    UND_COMM_RATE,
                    ORIGINAL_CURRENCY_CODE,
                    EXCHANGERATE,
                    CONVERSIONDATE,
                    ORIGINALPREMCURRENCY,
                    ORIGINALCOMMCURRENCY,
                    ACCOUNTING_CURRENCY_CODE,
                    BUSINESSTYPECODE,
                    ORIGINALSURCHARGECURRENCY,
                    ORIGINALMISCFEECURRENCY,
                    ORIGINALTAXCURRENCY,
                    POLICY_TRX_REASON,
                    POLICY_TRX_COMMENTS,
                    POLICY_TRX_PROCESSOR,
                    POLICY_PRODUCT_ID,
                    REINSDESIGNATIONCODE1,
                    REINSURANCE_DESIGNATION,
                    REINSDESIGNATIONCODE2,
                    REINSURANCE_DESIGNATION_2,
                    POLICYADMINFEESAMT,
                    ORIGINALPOLADMINFEECURRENCY,
					AORTA_TRX_ID,
					PREM_W_TRIA_ORIG,
					PREM_W_TRIA_USD,
					POLICY_ACCOUNT_ZIP,
					FAIRFAX_WORLDWIDE,
					FAIRFAXWORLDWIDERET,
					FAIRFAX_WORLDWIDE_ADJ_RET,
					ORIGINALFAIRWORLDRETCURRENCY,
					FAIRFAXWORLDWIDECOMM,
					ORIGINALFAIRWORLDCOMCURRENCY

          FROM      dbo.V_EDW_TRANSACTIONS_delta
        ) AS src
    ON dest.DARWIN_TRX_ID = src.DARWIN_TRX_ID
        AND dest.COVERAGE = src.COVERAGE
    WHEN MATCHED
        THEN UPDATE
          SET       DARWIN_TRX_ID = src.DARWIN_TRX_ID,
                    PRODUCTCODE = src.PRODUCTCODE,
                    COVERAGE = src.COVERAGE,
                    FINANCIAL_PRODUCT_GRP = src.FINANCIAL_PRODUCT_GRP,
                    PREMAMT = src.PREMAMT,
                    SURCHARGEAMT = src.SURCHARGEAMT,
                    COMMAMT = src.COMMAMT,
                    MISCFEEAMT = src.MISCFEEAMT,
                    TAXAMT = src.TAXAMT,
                    PATIENTCOMPAMT = src.PATIENTCOMPAMT,
                    HANDLINGFEEAMT = src.HANDLINGFEEAMT,
                    POLICY_TRX_EFF_DATE = src.POLICY_TRX_EFF_DATE,
                    POLICY_TRX_TYPE = src.POLICY_TRX_TYPE,
                    POLICY_EFF_DATE = src.POLICY_EFF_DATE,
                    POLICY_EXP_DATE = src.POLICY_EXP_DATE,
                    POLICY_TRX_PROCESS_DATE = src.POLICY_TRX_PROCESS_DATE,
                    POLICY_PRODUCT = src.POLICY_PRODUCT,
                    CARRIER_ABBREV = src.CARRIER_ABBREV,
                    POLICY_CARRIER = src.POLICY_CARRIER,
                    BRANCHDESC = src.BRANCHDESC,
                    POLICY_NUMBER = src.POLICY_NUMBER,
                    POLICY_ACCOUNT_NUMBER = src.POLICY_ACCOUNT_NUMBER,
                    POLICY_ACCOUNT_STATE = src.POLICY_ACCOUNT_STATE,
                    POLICY_PRODUCER_NUMBER = src.POLICY_PRODUCER_NUMBER,
                    POLICY_SUBID = src.POLICY_SUBID,
                    POLICY_TRX_BOOKING_DATE = src.POLICY_TRX_BOOKING_DATE,
                    POLICY_EARNINGS_END_DATE = src.POLICY_EARNINGS_END_DATE,
                    EARNEDPREMAMT = src.EARNEDPREMAMT,
                    EARNEDCOMMAMT = src.EARNEDCOMMAMT,
                    EARNEDPREMENDLASTMO = src.EARNEDPREMENDLASTMO,
                    EARNEDCOMMENDLASTMO = src.EARNEDCOMMENDLASTMO,
                    ASLOB = src.ASLOB,
                    AWLOBCODE = src.AWLOBCODE,
                    EDWLOBCODE = src.EDWLOBCODE,
                    RESERVEMAPPINGKEY = src.RESERVEMAPPINGKEY,
                    RESERVEGROUP = src.RESERVEGROUP,
                    PLAN_GROUP = src.PLAN_GROUP,
                    GOAL_PRODUCT_GRP = src.GOAL_PRODUCT_GRP,
                    LINE_OF_BUSINESS = src.LINE_OF_BUSINESS,
                    ASSUMEDBUSINESS = src.ASSUMEDBUSINESS,
                    v_type_of_org_id = src.v_type_of_org_id,
                    TRXBRANCHBUCODE = src.TRXBRANCHBUCODE,
                    UND_COMM_RATE = src.UND_COMM_RATE,
                    ORIGINAL_CURRENCY_CODE = src.ORIGINAL_CURRENCY_CODE,
                    EXCHANGERATE = src.EXCHANGERATE,
                    CONVERSIONDATE = src.CONVERSIONDATE,
                    ORIGINALPREMCURRENCY = src.ORIGINALPREMCURRENCY,
                    ORIGINALCOMMCURRENCY = src.ORIGINALCOMMCURRENCY,
                    ACCOUNTING_CURRENCY_CODE = src.ACCOUNTING_CURRENCY_CODE,
                    BUSINESSTYPECODE = src.BUSINESSTYPECODE,
                    ORIGINALSURCHARGECURRENCY = src.ORIGINALSURCHARGECURRENCY,
                    ORIGINALMISCFEECURRENCY = src.ORIGINALMISCFEECURRENCY,
                    ORIGINALTAXCURRENCY = src.ORIGINALTAXCURRENCY,
                    POLICY_TRX_REASON = src.POLICY_TRX_REASON,
                    POLICY_TRX_COMMENTS = src.POLICY_TRX_COMMENTS,
                    POLICY_TRX_PROCESSOR = src.POLICY_TRX_PROCESSOR,
                    POLICY_PRODUCT_ID = src.POLICY_PRODUCT_ID,
                    REINSDESIGNATIONCODE1 = src.REINSDESIGNATIONCODE1,
                    REINSURANCE_DESIGNATION = src.REINSURANCE_DESIGNATION,
                    REINSDESIGNATIONCODE2 = src.REINSDESIGNATIONCODE2,
                    REINSURANCE_DESIGNATION_2 = src.REINSURANCE_DESIGNATION_2,
                    POLICYADMINFEESAMT = src.POLICYADMINFEESAMT,
                    ORIGINALPOLADMINFEECURRENCY = src.ORIGINALPOLADMINFEECURRENCY,
					AORTA_TRX_ID = src.AORTA_TRX_ID,
					PREM_W_TRIA_ORIG = src.PREM_W_TRIA_ORIG,
					PREM_W_TRIA_USD = src.PREM_W_TRIA_USD,
 
					POLICY_ACCOUNT_ZIP = src.POLICY_ACCOUNT_ZIP,
					FAIRFAXWORLDWIDERET=SRC.FAIRFAXWORLDWIDERET,
					FAIRFAX_WORLDWIDE_ADJ_RET =SRC.FAIRFAX_WORLDWIDE_ADJ_RET,
					ORIGINALFAIRWORLDRETCURRENCY=SRC.ORIGINALFAIRWORLDRETCURRENCY,
					FAIRFAXWORLDWIDECOMM =SRC.FAIRFAXWORLDWIDECOMM,
					ORIGINALFAIRWORLDCOMCURRENCY=SRC.ORIGINALFAIRWORLDCOMCURRENCY
 

    WHEN NOT MATCHED BY TARGET
        THEN INSERT (
                      DARWIN_TRX_ID,
                      PRODUCTCODE,
                      COVERAGE,
                      FINANCIAL_PRODUCT_GRP,
                      PREMAMT,
                      SURCHARGEAMT,
                      COMMAMT,
                      MISCFEEAMT,
                      TAXAMT,
                      PATIENTCOMPAMT,
                      HANDLINGFEEAMT,
                      POLICY_TRX_EFF_DATE,
                      POLICY_TRX_TYPE,
                      POLICY_EFF_DATE,
                      POLICY_EXP_DATE,
                      POLICY_TRX_PROCESS_DATE,
                      POLICY_PRODUCT,
                      CARRIER_ABBREV,
                      POLICY_CARRIER,
                      BRANCHDESC,
                      POLICY_NUMBER,
                      POLICY_ACCOUNT_NUMBER,
                      POLICY_ACCOUNT_STATE,
                      POLICY_PRODUCER_NUMBER,
                      POLICY_SUBID,
                      POLICY_TRX_BOOKING_DATE,
                      POLICY_EARNINGS_END_DATE,
                      EARNEDPREMAMT,
                      EARNEDCOMMAMT,
                      EARNEDPREMENDLASTMO,
                      EARNEDCOMMENDLASTMO,
                      ASLOB,
                      AWLOBCODE,
                      EDWLOBCODE,
                      RESERVEMAPPINGKEY,
                      RESERVEGROUP,
                      PLAN_GROUP,
                      GOAL_PRODUCT_GRP,
                      LINE_OF_BUSINESS,
                      ASSUMEDBUSINESS,
                      v_type_of_org_id,
                      TRXBRANCHBUCODE,
                      UND_COMM_RATE,
                      ORIGINAL_CURRENCY_CODE,
                      EXCHANGERATE,
                      CONVERSIONDATE,
                      ORIGINALPREMCURRENCY,
                      ORIGINALCOMMCURRENCY,
                      ACCOUNTING_CURRENCY_CODE,
                      BUSINESSTYPECODE,
                      ORIGINALSURCHARGECURRENCY,
                      ORIGINALMISCFEECURRENCY,
                      ORIGINALTAXCURRENCY,
                      POLICY_TRX_REASON,
                      POLICY_TRX_COMMENTS,
                      POLICY_TRX_PROCESSOR,
                      POLICY_PRODUCT_ID,
                      REINSDESIGNATIONCODE1,
                      REINSURANCE_DESIGNATION,
                      REINSDESIGNATIONCODE2,
                      REINSURANCE_DESIGNATION_2,
                      POLICYADMINFEESAMT,
                      ORIGINALPOLADMINFEECURRENCY,
					  AORTA_TRX_ID,
					  PREM_W_TRIA_ORIG,
					  PREM_W_TRIA_USD,
					  POLICY_ACCOUNT_ZIP,
					FairFax_Worldwide,
					FairFaxWorldwideret,
					FairFax_Worldwide_adj_ret,
					ORIGINALFAIRWORLDRETCURRENCY,
					FAIRFAXWORLDWIDECOMM,
					ORIGINALFAIRWORLDCOMCURRENCY

                    )
          VALUES    ( src.DARWIN_TRX_ID,
                      src.PRODUCTCODE,
                      src.COVERAGE,
                      src.FINANCIAL_PRODUCT_GRP,
                      src.PREMAMT,
                      src.SURCHARGEAMT,
                      src.COMMAMT,
                      src.MISCFEEAMT,
                      src.TAXAMT,
                      src.PATIENTCOMPAMT,
                      src.HANDLINGFEEAMT,
                      src.POLICY_TRX_EFF_DATE,
                      src.POLICY_TRX_TYPE,
                      src.POLICY_EFF_DATE,
                      src.POLICY_EXP_DATE,
                      src.POLICY_TRX_PROCESS_DATE,
                      src.POLICY_PRODUCT,
                      src.CARRIER_ABBREV,
                      src.POLICY_CARRIER,
                      src.BRANCHDESC,
                      src.POLICY_NUMBER,
                      src.POLICY_ACCOUNT_NUMBER,
                      src.POLICY_ACCOUNT_STATE,
                      src.POLICY_PRODUCER_NUMBER,
                      src.POLICY_SUBID,
                      src.POLICY_TRX_BOOKING_DATE,
                      src.POLICY_EARNINGS_END_DATE,
                      src.EARNEDPREMAMT,
                      src.EARNEDCOMMAMT,
                      src.EARNEDPREMENDLASTMO,
                      src.EARNEDCOMMENDLASTMO,
                      src.ASLOB,
                      src.AWLOBCODE,
                      src.EDWLOBCODE,
                      src.RESERVEMAPPINGKEY,
                      src.RESERVEGROUP,
                      src.PLAN_GROUP,
                      src.GOAL_PRODUCT_GRP,
                      src.LINE_OF_BUSINESS,
                      src.ASSUMEDBUSINESS,
                      src.v_type_of_org_id,
                      src.TRXBRANCHBUCODE,
                      src.UND_COMM_RATE,
                      src.ORIGINAL_CURRENCY_CODE,
                      src.EXCHANGERATE,
                      src.CONVERSIONDATE,
                      src.ORIGINALPREMCURRENCY,
                      src.ORIGINALCOMMCURRENCY,
                      src.ACCOUNTING_CURRENCY_CODE,
                      src.BUSINESSTYPECODE,
                      src.ORIGINALSURCHARGECURRENCY,
                      src.ORIGINALMISCFEECURRENCY,
                      src.ORIGINALTAXCURRENCY,
                      src.POLICY_TRX_REASON,
                      src.POLICY_TRX_COMMENTS,
                      src.POLICY_TRX_PROCESSOR,
                      src.POLICY_PRODUCT_ID,
                      src.REINSDESIGNATIONCODE1,
                      src.REINSURANCE_DESIGNATION,
                      src.REINSDESIGNATIONCODE2,
                      src.REINSURANCE_DESIGNATION_2,
                      src.POLICYADMINFEESAMT,
                      src.ORIGINALPOLADMINFEECURRENCY,
					  src.AORTA_TRX_ID,
					  src.PREM_W_TRIA_ORIG,
					  src.PREM_W_TRIA_USD,
					  src.POLICY_ACCOUNT_ZIP,
					  src.FairFax_Worldwide,
					  src.FAIRFAXWORLDWIDERET,
					  src.FAIRFAX_WORLDWIDE_ADJ_RET,
					  src.ORIGINALFAIRWORLDRETCURRENCY,
					  src.FAIRFAXWORLDWIDECOMM,
					src.ORIGINALFAIRWORLDCOMCURRENCY

                    );

-- TRANSACTION ASLOB CODING ISSUE

            UPDATE  SRC_DRW_DB.dbo.V_EDW_TRANSACTIONS_FULL_WITH_CDC
            SET     ASLOB = CASE WHEN ASLOB = '010' THEN '10'
                                 WHEN ASLOB = '020' THEN '20'
                                 WHEN ASLOB = '051' THEN '51'
                                 WHEN ASLOB = '052' THEN '52'
                                 WHEN ASLOB = '080' THEN '80'
                                 WHEN ASLOB = '090' THEN '91'
                            END
            WHERE   ASLOB IN ( '010', '020', '051', '052', '080', '090' )

            UPDATE  SRC_DRW_DB.dbo.V_EDW_TRANSACTIONS_FULL_WITH_CDC
            SET     ASLOB = '91'
            WHERE   ASLOB = '90' 

-- Change product dept code for policy 0309-1722-P/1320745 from P1 to C6 for all transactions except darwin trx id 779309 & 783991. These transactions are 2014/09 and 2014/10 and offset.

            UPDATE  SRC_DRW_DB.dbo.V_EDW_TRANSACTIONS_FULL_WITH_CDC
            SET     AWLOBCODE = 'C6'
            WHERE   POLICY_SUBID = '1320745'
            AND		DARWIN_TRX_ID not in ('779309','783991')

-- TEMP FIX FOR ENGLAND SME POLICY TO BE REMOVED ONCE DRAGON STATE CODES ARE FIXED

            UPDATE  SRC_DRW_DB.dbo.V_EDW_TRANSACTIONS_FULL_WITH_CDC
            SET     POLICY_ACCOUNT_STATE = CASE WHEN POLICY_ACCOUNT_STATE = 'England'
                                                THEN 'UKENG'
                                                WHEN POLICY_ACCOUNT_STATE = 'Guernsey'
                                                THEN 'UKGU'
                                                WHEN POLICY_ACCOUNT_STATE = 'Isle of Man'
                                                THEN 'UKIM'
                                                WHEN POLICY_ACCOUNT_STATE = 'Isle of Wight'
                                                THEN 'UKIW'
                                                WHEN POLICY_ACCOUNT_STATE = 'Jersey'
                                                THEN 'UKJE'
                                                WHEN POLICY_ACCOUNT_STATE = 'Northern Ireland'
                                                THEN 'UKNI'
                                                WHEN POLICY_ACCOUNT_STATE = 'Scotland'
                                                THEN 'UKSCO'
                                                WHEN POLICY_ACCOUNT_STATE = 'Wales'
                                                THEN 'UKWA'
                                           END
            WHERE   POLICY_ACCOUNT_STATE IN ( 'England', 'Guernsey', 'Isle of Man',
                                              'Isle of Wight','Jersey', 'Northern Ireland',
                                              'Scotland', 'Wales' )

            UPDATE  SRC_DRW_DB.dbo.V_EDW_TRANSACTIONS_FULL_WITH_CDC
			SET		CARRIER_ABBREV = 'DSI',
					POLICY_CARRIER = 'Darwin Select Insurance Company'
			WHERE	CARRIER_ABBREV = 'AWSLIC'

             UPDATE  SRC_DRW_DB.dbo.V_EDW_TRANSACTIONS_FULL_WITH_CDC
			SET		CARRIER_ABBREV = 'DNA',
					POLICY_CARRIER = 'Darwin National Assurance Company'
			WHERE	CARRIER_ABBREV = 'AWSIC'

    -- update AWW dragon policy 0312-5667 to marine cargo, dragon does not have marine cargo policy type
			update [SRC_DRW_DB].[dbo].[V_EDW_SUBMISSION_FULL_WITH_CDC]
			set PRODUCTCODE = 'MSTP'
			   ,SUBPRODUCT = 'Stock Throughput'
			   ,POLICYCOVERAGETYPECODE = 'OCC'
			   ,SUBAWLOB = 'Stock Throughput'
			   ,SUBAWLOBCODE = 'C8'
			   ,SUBAWPRODUCTLINE = 'C8'
			   ,SUBAWT2CODE = 'Marine Cargo'
			   ,SUBEDWLOB = 'MSTP'
			where subid in (2948491,3120230,3413544,3679277,3953120,4218209)

			update [SRC_DRW_DB].[dbo].[V_EDW_TRANSACTIONS_FULL_WITH_CDC]
			set [PRODUCTCODE] = 'MSTP'
			   ,[POLICY_PRODUCT] = 'Stock Throughput'
			   ,[ASLOB] = '80'
			   ,[AWLOBCODE] = 'C8'
			   ,[EDWLOBCODE] = 'MSTP'
			where policy_subid in (2948491,3120230,3413544,3679277,3953120,4218209)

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

        SET @vs_user_message = ERROR_MESSAGE() ;
        SET @vn_error_severity = ERROR_SEVERITY() ;
        SET @vn_error_state = ERROR_STATE() ;

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH

