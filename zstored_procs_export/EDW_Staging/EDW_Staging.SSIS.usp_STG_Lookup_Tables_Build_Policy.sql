-- Database: EDW_Staging
-- Schema: SSIS
-- Procedure: usp_STG_Lookup_Tables_Build_Policy


CREATE PROCEDURE [SSIS].[usp_STG_Lookup_Tables_Build_Policy]
AS 

/*****************************************************************************
	**		Name:	SSIS.usp_STG_Lookup_Tables_Build_Policy

	* Purpose:	Conversion SP for d:\ETL_Staging_Scripts\LOOKUP_Tables_Build.sql
				
	* 
	*   07/24/2009	rmotiani
	*   11/02/2010: rmotiani removed all lloyds lookup tables and put them in seperate stored procs
		12/28/12	rmm		proc template
		1/17/13		rmm		changed from drops to truncates
		7/23/2013 	tq		added distinct to policy specific revenues to factor for new coverages
		7/30/2014 	tq		added coverage type = DATA filter to policy specific revenues 
    12/08/2014	RMG  Changed EDW_PREPROD.dbo.LOOKUP_POLICY_SPECIFIC_REVENUE load
                     to GROUP on PolicyNumber.
                     AccuRev 1110. INC0182127, CCB #4529.
    10/20/2017	RMG  Trim address data to appropriate length before inserting into LOOKUP_POLICY_ASSURED_ADDRESS.
                     AccuRev 4178.
    11/20/2017	RMG  Removing trims on LOOKUP_POLICY_ASSURED_ADDRESS fields as these should now be the correct length.
                     AccuRev 4263, Jira #: SD-20115, CCB #: 9492.
    02/12/2019	TAP  Update merge of LOOKUP_POLICY_ASSURED_ADDRESS to use temp table for performance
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
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP




	EXEC aw_edw.legacy.usp_load_map_policy_subset



    BEGIN TRY 

        BEGIN TRANSACTION 

		

-- 12 Policy Section
						TRUNCATE table edw_preprod.dbo.LOOKUP_POLICY_SECTION;
			insert    edw_preprod.dbo.LOOKUP_POLICY_SECTION (SECT_BE, [Section Name], [Section Code])
            SELECT	DISTINCT
                    BE_ID AS SECT_BE ,
                    BE_NAME AS [Section Name] ,
                    PLCY_PROD_SECT_CD AS [Section Code]
            
            FROM    edw_preprod.dbo.ATT_PLCY_PROD_SECT
            WHERE   END_DATE = '12/31/9999'
                    AND BE_NAME <> 'Not classified at this level'

 



-- 19 Policy Authorisation
truncate table edw_preprod.dbo.LOOKUP_POLICY_AUTH

            INSERT  INTO EDW_PREPROD.dbo.LOOKUP_POLICY_AUTH (PolicyNumber, MasterNumber, MasterSequence, EndorsementNumber, EndorsementDescription, AuthDate, Authoriser)
                    SELECT  LTRIM(RTRIM(ZUMA.MAPORF)) AS PolicyNumber ,
                            ZUEL.ELMANU AS MasterNumber ,
                            ZUEL.ELMASE AS MasterSequence ,
                            LTRIM(RTRIM(ZUEL.ELEDNO)) AS EndorsementNumber ,
                            LTRIM(RTRIM(ZHET.ETETDS)) AS EndorsementDescription ,
                            CASE WHEN ZUEL.ELDTSE = '0'
                                 THEN LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZUMA.MAICDT),
                                                              2, 6))), 4), 2)
                                      + '/'
                                      + RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZUMA.MAICDT),
                                                              2, 6))), 2)
                                      + '/20'
                                      + LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZUMA.MAICDT),
                                                              2, 6))), 2)
                                 ELSE LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZUEL.ELDTSE),
                                                              2, 6))), 4), 2)
                                      + '/'
                                      + RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZUEL.ELDTSE),
                                                              2, 6))), 2)
                                      + '/20'
                                      + LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZUEL.ELDTSE),
                                                              2, 6))), 2)
                            END AS AuthDate ,
                            ISNULL(CASE WHEN ELETCD = 'INC'
                                             AND ELELAN = '' THEN ZHDP.DPDPDS
                                        ELSE ZASR.SRNAME
                                   END, ZUEL.ELELAN) AS Authoriser
                    FROM    SRC_GENIUS_DB.dbo.ZHDPDF00_Department ZHDP
                            INNER JOIN SRC_GENIUS_DB.dbo.ZUMADF00_Master ZUMA ON ZHDP.DPDPCD = ZUMA.MADPCD
                            RIGHT OUTER JOIN SRC_GENIUS_DB.dbo.ZUELDF00_EndorsementLog ZUEL
                            INNER JOIN SRC_GENIUS_DB.dbo.ZHETDF00_EndorsementType ZHET ON ZUEL.ELETCD = ZHET.ETETCD
                            LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZASRDF00_User ZASR ON ZUEL.ELELAN = ZASR.SRUSER ON ZUMA.MAMANU = ZUEL.ELMANU
                                                              AND ZUMA.MAMASE = ZUEL.ELMASE
                    WHERE   ZUMA.MAPORF IS NOT NULL






-- LOOKUP POLICY CONTACTS (for CRM)
			
			truncate table EDW_PREPROD.dbo.LOOKUP_POLICY_CONTACTS ;
			insert    EDW_PREPROD.dbo.LOOKUP_POLICY_CONTACTS (ContactCode, ContactName, FirstName, LastName, Title, JobTitle, Telephone, email, PolicyNumber, NameInvolvementCode, NameInvolvement, MasterNumber, MasterSequence, PolicyCode, Broker_Code, Assured_Code, OriginatingBroker_Code)
                  SELECT DISTINCT
                    CONVERT(VARCHAR(255), LTRIM(RTRIM(ZNNA.NANACD))) COLLATE Latin1_General_CI_AI AS ContactCode ,
                    CONVERT(VARCHAR(255), LTRIM(RTRIM(ZNNA.NANANM))) COLLATE Latin1_General_CI_AI AS ContactName ,
                    CONVERT(VARCHAR(255), LTRIM(RTRIM(ZNNP.NPNPN2))) AS FirstName ,
                    CONVERT(VARCHAR(255), LTRIM(RTRIM(ZNNP.NPNPN1))) AS LastName ,
                    CONVERT(VARCHAR(255), LTRIM(RTRIM(ZNNP.NPTINM))) AS Title ,
                    CONVERT(VARCHAR(255), LTRIM(RTRIM(ZNNP.NPPHNM))) AS JobTitle ,
                    CONVERT(VARCHAR(255), LTRIM(RTRIM(ZNNP.NPTEAZ))) AS Telephone ,
                    LTRIM(RTRIM(ZNNP.NPMLAZ)) + LTRIM(RTRIM(ZNNP.NPKWAZ)) AS email ,
                    CONVERT(VARCHAR(255), LTRIM(RTRIM(ZUMA.MAPORF))) COLLATE Latin1_General_CI_AI AS PolicyNumber ,
                    LTRIM(RTRIM(ZUNI.NINUCD)) COLLATE Latin1_General_CI_AI AS NameInvolvementCode ,
                    LTRIM(RTRIM(ZHNK.NKNUDS)) COLLATE Latin1_General_CI_AI AS NameInvolvement ,
                    CONVERT(VARCHAR(255), LTRIM(RTRIM(ZUNI.NIMANU))) COLLATE Latin1_General_CI_AI AS MasterNumber ,
                    CONVERT(VARCHAR(255), LTRIM(RTRIM(ZUNI.NIMASE))) COLLATE Latin1_General_CI_AI AS MasterSequence ,
                    CONVERT(VARCHAR(255), LTRIM(RTRIM(ZUNI.NIMANU)))
                    + LTRIM(RTRIM(ZUNI.NIMASE)) COLLATE Latin1_General_CI_AI AS PolicyCode ,
                    CONVERT(VARCHAR(255), LTRIM(RTRIM(ZUNI_BRK.NINACD))) COLLATE Latin1_General_CI_AI AS Broker_Code ,
                    CONVERT(VARCHAR(255), LTRIM(RTRIM(ZUNI_ASD.NINACD))) COLLATE Latin1_General_CI_AI AS Assured_Code ,
                    CONVERT(VARCHAR(255), LTRIM(RTRIM(ZUNI_ORBSBP.NINACD))) COLLATE Latin1_General_CI_AI AS OriginatingBroker_Code
            
            FROM    SRC_GENIUS_DB.dbo.ZUNIDF00_NameInvolvement ZUNI
                    INNER JOIN SRC_GENIUS_DB.dbo.ZHNKDF00_NameUsageType ZHNK ON ZUNI.NINUCD = ZHNK.NKNUCD
                    INNER JOIN SRC_GENIUS_DB.dbo.ZNNADF00_Name ZNNA ON ZUNI.NINACD = ZNNA.NANACD
                    INNER JOIN SRC_GENIUS_DB.dbo.ZUMADF00_Master ZUMA ON ZUNI.NIMANU = ZUMA.MAMANU
                                                              AND ZUNI.NIMASE = ZUMA.MAMASE
                    INNER JOIN SRC_GENIUS_DB.dbo.ZUNIDF00_NameInvolvement ZUNI_BRK ON ZUNI.NIMANU = ZUNI_BRK.NIMANU
                                                              AND ZUNI.NIMASE = ZUNI_BRK.NIMASE
                    INNER JOIN SRC_GENIUS_DB.dbo.ZUNIDF00_NameInvolvement ZUNI_ASD ON ZUNI.NIMANU = ZUNI_ASD.NIMANU
                                                              AND ZUNI.NIMASE = ZUNI_ASD.NIMASE
                    INNER JOIN SRC_GENIUS_DB.dbo.ZNNPDF00_PersonDetail ZNNP ON ZNNA.NANACD = ZNNP.NPNACD
                    INNER JOIN SRC_GENIUS_DB.dbo.ZUNIDF00_NameInvolvement ZUNI_ORBSBP ON ZUNI.NIMANU = ZUNI_ORBSBP.NIMANU
                                                              AND ZUNI.NIMASE = ZUNI_ORBSBP.NIMASE
            WHERE   ( ZUNI.NINIMS <> '2' )
                    AND ( ZUNI_BRK.NINUCD IN ( 'ABK', 'BRK', 'DBR', 'DDB',
                                               'LBR ', 'LDB', 'NBK', 'UBR' ) )
                    AND ( LTRIM(RTRIM(ZUNI.NINUCD)) COLLATE Latin1_General_CI_AI IN (
                          'ASC', 'BCO', 'ORC' ) )
                    AND ( ZUNI_ASD.NINUCD IN ( 'ASD' ) )
                    AND ( ZUNI_BRK.NINIMS <> '2' )
                    AND ( ZUNI_ASD.NINIMS <> '2' )
                    AND ( ZUNI_ORBSBP.NINIMS <> '2' )
                    AND ( ZUNI_ORBSBP.NINUCD IN ( 'ORB', 'SBP' ) )
--ORDER BY CONVERT(varchar(255), LTRIM(RTRIM(ZUMA.MAPORF))) COLLATE Latin1_General_CI_AI


            UPDATE  EDW_PREPROD.dbo.LOOKUP_POLICY_CONTACTS
            SET     email = REPLACE(REPLACE(REPLACE(REPLACE(email, ')', '.'),
                                                    '>', '.'), '@.', '@'), '`',
                                    '')

            UPDATE  EDW_PREPROD.dbo.LOOKUP_POLICY_CONTACTS
            SET     email = 'philip.savage@millerinsurance.com'
            WHERE   email = 'philip.savage@miller_insurance.com'

            UPDATE  EDW_PREPROD.dbo.LOOKUP_POLICY_CONTACTS
            SET     email = 'philip.savage@millerinsurance.com'
            WHERE   email = 'philip.savage@miller_insurance.com'




-- lookup policy assured contacts 
truncate TABLE EDW_PREPROD.dbo.LOOKUP_POLICY_ASSUREDCONTACTS             
			insert    EDW_PREPROD.dbo.LOOKUP_POLICY_ASSUREDCONTACTS (ContactCode, ContactName, FirstName, LastName, Title, JobTitle, Telephone, email, PolicyNumber, NameInvolvementCode, NameInvolvement, MasterNumber, MasterSequence, PolicyCode, Assured_Code)
            SELECT DISTINCT
                    CONVERT(VARCHAR(255), LTRIM(RTRIM(ZNNA.NANACD))) COLLATE Latin1_General_CI_AI AS ContactCode ,
                    CONVERT(VARCHAR(255), LTRIM(RTRIM(ZNNA.NANANM))) COLLATE Latin1_General_CI_AI AS ContactName ,
                    CONVERT(VARCHAR(255), LTRIM(RTRIM(ZNNP.NPNPN2))) AS FirstName ,
                    CONVERT(VARCHAR(255), LTRIM(RTRIM(ZNNP.NPNPN1))) AS LastName ,
                    CONVERT(VARCHAR(255), LTRIM(RTRIM(ZNNP.NPTINM))) AS Title ,
                    CONVERT(VARCHAR(255), LTRIM(RTRIM(ZNNP.NPPHNM))) AS JobTitle ,
                    CONVERT(VARCHAR(255), LTRIM(RTRIM(ZNNP.NPTEAZ))) AS Telephone ,
                    LTRIM(RTRIM(ZNNP.NPMLAZ)) + LTRIM(RTRIM(ZNNP.NPKWAZ)) AS email ,
                    CONVERT(VARCHAR(255), LTRIM(RTRIM(ZUMA.MAPORF))) COLLATE Latin1_General_CI_AI AS PolicyNumber ,
                    LTRIM(RTRIM(ZUNI.NINUCD)) COLLATE Latin1_General_CI_AI AS NameInvolvementCode ,
                    LTRIM(RTRIM(ZHNK.NKNUDS)) COLLATE Latin1_General_CI_AI AS NameInvolvement ,
                    CONVERT(VARCHAR(255), LTRIM(RTRIM(ZUNI.NIMANU))) COLLATE Latin1_General_CI_AI AS MasterNumber ,
                    CONVERT(VARCHAR(255), LTRIM(RTRIM(ZUNI.NIMASE))) COLLATE Latin1_General_CI_AI AS MasterSequence ,
                    CONVERT(VARCHAR(255), LTRIM(RTRIM(ZUNI.NIMANU)))
                    + LTRIM(RTRIM(ZUNI.NIMASE)) COLLATE Latin1_General_CI_AI AS PolicyCode ,
                    CONVERT(VARCHAR(255), LTRIM(RTRIM(ZUNI_ASD.NINACD))) COLLATE Latin1_General_CI_AI AS Assured_Code
            
            FROM    SRC_GENIUS_DB.dbo.ZUNIDF00_NameInvolvement ZUNI
                    INNER JOIN SRC_GENIUS_DB.dbo.ZHNKDF00_NameUsageType ZHNK ON ZUNI.NINUCD = ZHNK.NKNUCD
                    INNER JOIN SRC_GENIUS_DB.dbo.ZNNADF00_Name ZNNA ON ZUNI.NINACD = ZNNA.NANACD
                    INNER JOIN SRC_GENIUS_DB.dbo.ZUMADF00_Master ZUMA ON ZUNI.NIMANU = ZUMA.MAMANU
                                                              AND ZUNI.NIMASE = ZUMA.MAMASE
                    INNER JOIN SRC_GENIUS_DB.dbo.ZUNIDF00_NameInvolvement ZUNI_ASD ON ZUNI.NIMANU = ZUNI_ASD.NIMANU
                                                              AND ZUNI.NIMASE = ZUNI_ASD.NIMASE
                    INNER JOIN SRC_GENIUS_DB.dbo.ZNNPDF00_PersonDetail ZNNP ON ZNNA.NANACD = ZNNP.NPNACD
            WHERE   ( ZUNI.NINIMS <> '2' )
                    AND ( LTRIM(RTRIM(ZUNI.NINUCD)) COLLATE Latin1_General_CI_AI IN (
                          'ASC' ) )
                    AND ( ZUNI_ASD.NINIMS <> '2' )
                    AND ( ZUNI_ASD.NINUCD IN ( 'ASD' ) )
--ORDER BY CONVERT(varchar(255), LTRIM(RTRIM(ZUMA.MAPORF))) COLLATE Latin1_General_CI_AI



            UPDATE  EDW_PREPROD.dbo.LOOKUP_POLICY_ASSUREDCONTACTS
            SET     email = REPLACE(REPLACE(REPLACE(REPLACE(email, ')', '.'),
                                                    '>', '.'), '@.', '@'), '`',
                                    '')

            UPDATE  EDW_PREPROD.dbo.LOOKUP_POLICY_ASSUREDCONTACTS
            SET     email = 'philip.savage@millerinsurance.com'
            WHERE   email = 'philip.savage@miller_insurance.com'

            UPDATE  EDW_PREPROD.dbo.LOOKUP_POLICY_ASSUREDCONTACTS
            SET     email = 'philip.savage@millerinsurance.com'
            WHERE   email = 'philip.savage@miller_insurance.com';

---use EDW_PREPROD

		
SELECT  ASSRD_CD AS Assured_Code,
        BE_NAME AS Assured_Name,
        ASSRD_LEGAL_NM AS Assured_Legal_Name,
        ASSRD_ADDR_NM AS Assured_Address_Name,
        ASSRD_ADDR AS Assured_Address,
        ASSRD_ADDR_1 AS Assured_Address_Line_1,
        ASSRD_ADDR_2 AS Assured_Address_Line_2,
        ASSRD_ADDR_3 AS Assured_Address_Line_3,
        ASSRD_ADDR_4 AS Assured_Address_Line_4,
        ASSRD_ADDR_5 AS Assured_Address_Line_5,
        ASSRD_POSTAL_CD AS Assured_Postal_Code,
        ASSRD_PHONE_NBR AS Assured_Phone_Number,
        ASSRD_FAX_NBR AS Assured_FAX_Number,
        ASSRD_ST AS Assured_State,
        ASSRD_CTRY AS Assured_Country,
        ASSRD_REG AS Assured_Region,
        ASSRD_D_AND_B AS Assured_D_B,
        ASSRD_FORTUNE_500 AS Assured_Fortune_500,
        ASSR_RPII_FLG AS Assured_RPII_Flag,
        ASSRD_MKT_CAP AS Assured_Market_Capital,
        ASSRD_ANN_REV AS Assured_Total_Revenue,
        Assured_Total_Revenue AS Assured_Revenue_US,
        ASSRD_NAIC AS Assured_NAIC,
        NAIC_2007_Assured.US_Industry AS Assured_NAIC_US_Industry,
        NAIC_2007_Assured.Sector AS Assured_NAIC_Sector,
        NAIC_2007_Assured.Subsector AS Assured_NAIC_Subsector,
        NAIC_2007_Assured.Industry_Group AS Assured_NAIC_Industry_Group,
        NAIC_2007_Assured.Industry AS Assured_NAIC_Industry
    into #temp_assrd_updates
    FROM EDW_PREPROD.cognos.ATT_ASSRD ass
        LEFT OUTER JOIN EDW_PREPROD.dbo.NAIC_2007 NAIC_2007_Assured
            ON ass.ASSRD_NAIC = NAIC_2007_Assured.NAIC_Code COLLATE DATABASE_DEFAULT 
    WHERE 1 = 1
          AND ass.START_DATE > GETDATE() - 3
          AND end_date = '9999-12-31'
		 AND ass.assrd_cd NOT IN ('PSG0636701_LIM YAN NÉE CHARMAINE','PSG0693919_AHT DECOR PTE LTD')

MERGE EDW_PREPROD..LOOKUP_POLICY_ASSURED_ADDRESS t
USING
(
SELECT Assured_Code,
        Assured_Name,
        Assured_Legal_Name,
        Assured_Address_Name,
        Assured_Address,
	    Assured_Address_Line_1,
	    Assured_Address_Line_2,
	    Assured_Address_Line_3,
	    Assured_Address_Line_4,
	    Assured_Address_Line_5,
        Assured_Postal_Code,
        Assured_Phone_Number,
        Assured_FAX_Number,
        Assured_State,
        Assured_Country,
        Assured_Region,
        Assured_D_B,
        Assured_Fortune_500,
        Assured_RPII_Flag,
        Assured_Market_Capital,
        Assured_Total_Revenue,
        Assured_Revenue_US,
        Assured_NAIC,
        Assured_NAIC_US_Industry,
        Assured_NAIC_Sector,
        Assured_NAIC_Subsector,
        Assured_NAIC_Industry_Group,
        Assured_NAIC_Industry
    FROM #temp_assrd_updates
) AS s
ON s.Assured_Code = t.Assured_Code COLLATE DATABASE_DEFAULT
WHEN NOT MATCHED BY TARGET THEN
    INSERT
    (
        Assured_Code,
        Assured_Name,
        Assured_Legal_Name,
        Assured_Address_Name,
        Assured_Address,
        Assured_Address_Line_1,
        Assured_Address_Line_2,
        Assured_Address_Line_3,
        Assured_Address_Line_4,
        Assured_Address_Line_5,
        Assured_Postal_Code,
        Assured_Phone_Number,
        Assured_FAX_Number,
        Assured_State,
        Assured_Country,
        Assured_Region,
        Assured_D_B,
        Assured_Fortune_500,
        Assured_RPII_Flag,
        Assured_Market_Capital,
        Assured_Total_Revenue,
        Assured_Revenue_US,
        Assured_NAIC,
        Assured_NAIC_US_Industry,
        Assured_NAIC_Sector,
        Assured_NAIC_Subsector,
        Assured_NAIC_Industry_Group,
        Assured_NAIC_Industry
    )
    VALUES
    (s.Assured_Code,
        s.Assured_Name,
        s.Assured_Legal_Name,
        s.Assured_Address_Name,
        s.Assured_Address,
        s.Assured_Address_Line_1,
        s.Assured_Address_Line_2,
        s.Assured_Address_Line_3,
        s.Assured_Address_Line_4,
        s.Assured_Address_Line_5,
        s.Assured_Postal_Code,
        s.Assured_Phone_Number,
        s.Assured_FAX_Number,
        s.Assured_State,
        s.Assured_Country,
        s.Assured_Region,
        s.Assured_D_B,
        s.Assured_Fortune_500,
        s.Assured_RPII_Flag,
        s.Assured_Market_Capital,
        s.Assured_Total_Revenue,
        s.Assured_Revenue_US,
        s.Assured_NAIC,
        s.Assured_NAIC_US_Industry,
        s.Assured_NAIC_Sector,
        s.Assured_NAIC_Subsector,
        s.Assured_NAIC_Industry_Group,
        s.Assured_NAIC_Industry
    )
WHEN MATCHED THEN
    UPDATE SET 
        Assured_Name = s.Assured_Name,
        Assured_Legal_Name = s.Assured_Legal_Name,
        Assured_Address_Name = s.Assured_Address_Name,
        Assured_Address = s.Assured_Address,
        Assured_Address_Line_1 = s.Assured_Address_Line_1,
        Assured_Address_Line_2 = s.Assured_Address_Line_2,
        Assured_Address_Line_3 = s.Assured_Address_Line_3,
        Assured_Address_Line_4 = s.Assured_Address_Line_4,
        Assured_Address_Line_5 = s.Assured_Address_Line_5,
        Assured_Postal_Code = s.Assured_Postal_Code,
        Assured_Phone_Number = s.Assured_Phone_Number,
        Assured_FAX_Number = s.Assured_FAX_Number,
        Assured_State = s.Assured_State,
        Assured_Country = s.Assured_Country,
        Assured_Region = s.Assured_Region,
        Assured_D_B = s.Assured_D_B,
        Assured_Fortune_500 = s.Assured_Fortune_500,
        Assured_RPII_Flag = s.Assured_RPII_Flag,
        Assured_Market_Capital = s.Assured_Market_Capital,
        Assured_Total_Revenue = s.Assured_Total_Revenue,
        Assured_Revenue_US = s.Assured_Revenue_US,
        Assured_NAIC = s.Assured_NAIC,
        Assured_NAIC_US_Industry = s.Assured_NAIC_US_Industry,
        Assured_NAIC_Sector = s.Assured_NAIC_Sector,
        Assured_NAIC_Subsector = s.Assured_NAIC_Subsector,
        Assured_NAIC_Industry_Group = s.Assured_NAIC_Industry_Group,
        Assured_NAIC_Industry = s.Assured_NAIC_Industry
		;

		-- lookup policy SUBPRODUCT
		TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_POLICY_SUBPRODUCT
			insert    EDW_PREPROD.dbo.LOOKUP_POLICY_SUBPRODUCT (policy_subproduct)
            SELECT DISTINCT            policy_subproduct
            
            FROM    edw_preprod.dbo.att_plcy_edw
            WHERE   end_date = '12/31/9999'
                    AND policy_subproduct IS NOT NULL
                    AND policy_subproduct <> 'Not classified at this level'




-- lookup policy specific addresses
									
				      
            truncate TABLE EDW_PREPROD.dbo.LOOKUP_Policy_Specific_Address

            insert    EDW_PREPROD.dbo.LOOKUP_Policy_Specific_Address (PolicyNumber, MasterNumber, MasterSequence, CompanyName, CompanyCode, AddressLine1, AddressLine2, AddressLine3, AddressLine4, AddressLine5, Region_Code, Country_Code, State_Code, Region, Country, [State])
                   SELECT DISTINCT
                    master.maporf COLLATE Latin1_General_CI_AI AS PolicyNumber ,
                    master.MAMANU COLLATE Latin1_General_CI_AI AS MasterNumber ,
                    master.MAMASE COLLATE Latin1_General_CI_AI AS MasterSequence ,
                    specName.NANANM COLLATE Latin1_General_CI_AI AS CompanyName ,
                    specName.NANACD COLLATE Latin1_General_CI_AI AS CompanyCode ,
                    addr.adadl1 COLLATE Latin1_General_CI_AI AS AddressLine1 ,
                    addr.adadl2 COLLATE Latin1_General_CI_AI AS AddressLine2 ,
                    addr.adadl3 COLLATE Latin1_General_CI_AI AS AddressLine3 ,
                    addr.adadl4 COLLATE Latin1_General_CI_AI AS AddressLine4 ,
                    addr.adadl5 COLLATE Latin1_General_CI_AI AS AddressLine5 ,
                    addrCountry.aqa1cd COLLATE Latin1_General_CI_AI AS Region_Code ,
                    addrCountry.aqa2cd COLLATE Latin1_General_CI_AI AS Country_Code ,
                    addrCountry.aqa3cd COLLATE Latin1_General_CI_AI AS State_Code ,
                    reg.aaaads COLLATE Latin1_General_CI_AI AS Region ,
                    ct.aaaads COLLATE Latin1_General_CI_AI AS Country ,
                    ISNULL(st.aaaads, '') COLLATE Latin1_General_CI_AI AS State

            FROM    src_genius_db.dbo.ZUMADF00_master AS master
                    INNER JOIN src_genius_db.dbo.ZUNIDF00_NameInvolvement AS nameInvolve ON master.MAMANU = nameInvolve.NIMANU
                                                              AND master.mamase = nameinvolve.nimase
                                                              AND nameInvolve.NINUCD = 'PSA'
                                                              AND nameInvolve.ninims = '1'
                    INNER JOIN src_genius_db.dbo.ZNNADF00_Name AS specName ON nameInvolve.NINACD = specName.NANACD
                    INNER JOIN src_genius_db.dbo.ZNNZDF00_NametoAddress AS nameAddr ON specName.NANACD = nameAddr.NZNACD
                    INNER JOIN src_genius_db.dbo.ZNADDF00_postaladdress AS addr ON nameAddr.NZADCD = addr.ADADCD
                    INNER JOIN src_genius_db.dbo.ZNAQDF00_addressheader AS addrCountry ON addr.ADADCD = addrCountry.AQADCD
                    LEFT OUTER JOIN src_genius_db.dbo.ZHAADF00_Area AS reg ON addrCountry.aqa1cd = reg.aaaacd
                    LEFT OUTER JOIN src_genius_db.dbo.ZHAADF00_Area AS ct ON addrCountry.aqa2cd = ct.aaaacd
                    LEFT OUTER JOIN src_genius_db.dbo.ZHAADF00_Area AS st ON addrCountry.aqa3cd = st.aaaacd




-- lookup primary exchange values from genius

            truncate TABLE EDW_PREPROD.dbo.LOOKUP_POLICY_ASSURED_EXCHANGE
						
            insert    edw_preprod.dbo.LOOKUP_POLICY_ASSURED_EXCHANGE (CompanyCode, ExchangeShortCode, Exchange)
            SELECT DISTINCT
                    LTRIM(RTRIM(N8NACD)) COLLATE Latin1_General_CI_AI AS CompanyCode ,
                    LTRIM(RTRIM(zhav.AVAVSD)) COLLATE Latin1_General_CI_AI AS ExchangeShortCode ,
                    LTRIM(RTRIM(avavds)) COLLATE Latin1_General_CI_AI AS Exchange
            
            FROM    src_genius_db.dbo.ZNN8DF00_AdditionalDetails znn8
                    INNER JOIN src_genius_db.dbo.ZHAVDF00_Value zhav ON znn8.N8AT29 = zhav.AVVLCD
                                                              AND znn8.N8AT30 = zhav.AVAVCD
            WHERE   N8AT29 = 'PX'
                    AND N8AT30 <> ''
                    AND AVAVSD <> 'N/A'

						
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

