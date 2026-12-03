-- Database: EDW_Staging
-- Schema: SSIS
-- Procedure: usp_STG_Lookup_Tables_Build_Others


CREATE PROCEDURE ssis.usp_STG_Lookup_Tables_Build_Others
AS /*****************************************************************************
	**		Name:	EDW_Staging.SSIS.usp_STG_Lookup_Tables_Build_Others.sql

	07/24/2009	rmotiani
	11/02/2010 	rmotiani		removed all lloyds lookup tables and put them in seperate stored procs
	01/24/12	Vikram Bade		Initial Script
	01/24/12	Vikram Bade		The table  EDW_PREPROD.dbo.LOOKUP_DRAGON_RI_TREATY is loaded by the Procede_Outward_RI_Lookup_Tables.dtsx Package.
						The Procede package runs before running this procedure.
						So, we need to comment the code which drops and re-creates the table.
	03/09/12	Vikram Bade		The table EDW_PREPROD.dbo.LOOKUP_DRAGON_TREATY_PARTICIPANTS is loaded by Procede_Outward_RI_Lookup_Tables.dtsx
	03/21/12    	Masha Shtaveman     	Delete and re-load Dragon data into EDW_PREPROD.dbo.LOOKUP_DRAGON_RI_TREATY table, Procede package does not truncate the table
	05/22/2012  	Tom Quinn		Added OFAC
	7/11/12	    	RMM			changed zuma.maporf from CHAR 15 to VARCHAR 75 for SAS_POLICY join which hangs for 30 mins
	10/15/12	Tom Quinn		added attachment date to EDW_PREPROD.DBO.LOOKUP_PROCEDE_SEVERITY_LISTING	
	11/26/12	Tom Pickrell		Update proc for subid >= 1000000
	12/26/12	Tom Pickrell		Performance tune
	12/28/12	rmm			proc template
	1/14/13		rmm			changed all tables from drops to truncate
	1/30/13		tap			performance tune
	2/4/13		tap			performance tune
	10/3/13		Tom Quinn		Risk Management Tables
	11/20/13   	mas			Modified population of edw_preprod.dbo.lookup_procede_policy_listing
	12/05/13    	mas			Modified criteria of edw_preprod.dbo.LOOKUP_PROCEDE_TREATYPREM population
	12/17/13    	Tom Quinn		Change to OFAC tables to remove commas from legal names
	04/03/14	Tom Quinn		Revise OB data on OFAC Reports - Regular and Payees
	04/25/14	Tom Quinn		Remove tabs, line breaks and carriage returns from OFAC data	
	04/29/14	Tom Quinn		ELTO tables Population
	06/06/14	Tom Pickrell		Update risk management table sql to only pull the latest rows for each policy into the tables
	06/09/14	Tom Pickrell		Add DBA lookup tables from dragon
	06/10/14	Tom Pickrell		Add Property surplus lines lookup from dragon
	06/18/14	Tom Pickrell		Add underlying layers from dragon
	07/14/14	Tom Quinn		ELTO add source
	08/05/14	Tom Pickrell		Add ACCOUNT_COORDINATOR,ISSUANCE_DATE,INCEPTION_DATE & ASSRD_NAME to Property surplus lines lookup table
	08/11/14	Tom Pickrell		Add PLCY_ADMITTED_FLAG & INSURER_NAME to Property surplus lines lookup table
	09/24/14	Tom Pickrell		Fix query for LOOKUP_PROCEDE_SEVERITY_LISTING table, union had select * in two tables and the columns no longer match
	10/16/14	Tom Quinn		Add logic to exclude submissions for ELTO
	10/28/14	Tom Quinn		ELTO Primary / Excess logic
	10/28/14	Tom Quinn		ELTO Primary / Excess logic - GBP conversion for OB
	**		01/28/2015		Robert Mc Gonigle  Separated each table load out of
	**                                   	EDW_Staging.SSIS.usp_STG_Lookup_Tables_Build_Others
	**                                   	into individual stored procs in EDW_PREPROD.
	**                                   	AccuRev 1210, INC0187529, CCB #4695.
	**
	06/22/2015  Edwin Ignaci		Seperated each Policy Lookup tables Truncate & Load scripts from Procedure:[SRC_DRW_DB].[SSIS].[usp_DRW_Data_Extracts_Policy_Tables]
	**					into individual stored procedures in EDW_PREPROD: AccuRev Issue # 1475
	06/24/2015  Edwin Ignaci		Added New EXECUTE Procedure  scripts added   to this Exec Proc list.

	06/26/2015  Edwin Ignaci		10 New EXECUTE Procedure  scripts added   to this Exec list.		
	06/30/2015  Edwin Ignaci		11 New EXECUTE Procedure  scripts added   to this Exec list.	
	07/01/2015  Edwin Ignaci		10 New EXECUTE Procedure  scripts added   to this Exec list.	
	07/14/2015  Edwin Ignaci		10 New EXECUTE Procedure  scripts added   to this Exec list.	
	07/16/2015  Edwin Ignaci		10 New EXECUTE Procedure  scripts added   to this Exec list.	
	07/22/2015  Edwin Ignaci		29 New EXECUTE Procedure  scripts added   to this Exec list.	
	07/28/2015  Edwin Ignaci		6 New EXECUTE Procedure  scripts added    to this Exec list.	
	08/18/2015  Tom Q				1 New EXECUTE Procedure  script added   - Genius AWW Consolidated Invoice

	08/20/2015  Edwin Ignaci		9 New EXECUTE Procedure  scripts added  to this Exec list.	
	09/03/2015	Edwin Ignaci		7 New EXECUTE Procedure  scripts added  to this Exec list.

	09/21/2015	Edwin Ignaci		EXEC EDW_PREPROD.[dbo].[usp_load_LOOKUP_POLICY_CASUALTY] -- removed from the Execution list
	**					Having said, [dbo].[LOOKUP_DRAGON_POLICY_CASUALTY] table Truncate and Insert code has been added to 
	**					Procedure: SRC_DRW_DB.[SSIS].[usp_DRW_Att_Plcy_Drw_Map_Policy_DRW]

	11/03/2015  Edwin Ignaci		1 New EXECUTE Procedure  script added  to this Exec list.

	12/18/2015  Edwin Ignaci		2 New EXECUTE Procedure  scripts added  to this Exec list.
	12/22/2015  Edwin Ignaci		4 New EXECUTE Procedure  scripts added  to this Exec list.

	01/19/2016  Edwin Ignaci		2 New EXECUTE Procedure  scripts added  to this Exec list.

	02/09/2016  Edwin Ignaci		1 New EXECUTE Procedure  scripts added  to this Exec list.

	02/09/2016  Kevin Broderick		1 New EXECUTE Procedure  scripts added  to this Exec list.
											usp_load_LOOKUP_POLICY_ADDITIONAL_DETAILS

	03/01/2016	Kevin Broderick		2 New EXECUTE Procedure  scripts added  to this Exec list.
											usp_load_LOOKUP_POLICY_NOTES
											usp_load_LOOKUP_POLICY_NOTES_PIVOT

	03/16/2016	Edwin Ignaci			3 New EXECUTE Procedure  scripts added  to this Exec list.
											dbo.usp_load_LOOKUP_POLICY_RPG	
											dbo.usp_load_LOOKUP_POLICY_RPG_AL				
											dbo.usp_load_LOOKUP_POLICY_RPG_GL

	04/05/2016		Edwin Ignaci		2 New EXECUTE Procedure  scripts added  to this Exec list.
											dbo.usp_load_LOOKUP_POLICY_FRAMEWRX
											dbo.usp_load_LOOKUP_POLICY_FRAMEWRX_VENDOR

	05/10/2016		Edwin Ignaci		1 new Execute Procedure script added (dbo.usp_load_LOOKUP_POLICY_MEDICAL)	

	05/23/2016  	Edwin Ignaci		9 new Execute Procedure Scripts added 

	06/10/2016		Edwin Ignaci		5 New EXECUTE Procedure  scripts added  to this Exec list.

	07/15/2016		Kevin Broderick		1 New EXECUTE Procedure  scripts added  to this Exec list.
											dbo.usp_load_LOOKUP_FX_RATES request by COT for Cognos report

	08/10/2016		Kevin Broderick		Moving LOOKUP_FX_RATES and LOOKUP_POLICY_ADDITIONAL_DETAILS to SSIS.usp_STG_EDW_Reference_Dimensions
										for earlier execution.

	08/12/2016		Edwin Ignaci	   Removed lookup IMBR, IMCOP, IMPKG2, IMWLL procedure executions and added in SRC_DRW_DB.SSIS.usp_DRW_Att_Plcy_Drw_Map_Policy_DRW proc
	11/17/2016		Tom Pickrell	   Removed call to usp_load_LOOKUP_DRAGON_RI_TREATY from this procedure, moved to usp_STG_Lookup_Participation
	11/28/2016    Robert Mc Gonigle  Added call to EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_QUOTE_DATES. AccuRev 3066. INC0285841, CCB #7845.
	16-Dec-2016		Edwin Ignaci		Added dbo.usp_Load_Lookup_SuretyReport_Tables procedure to load Quarterly Surety Lookup tables in EDW_PREPROD
	22-Dec-2016		Edwin Ignaci		ADDED exe scrript for procedure dbo.usp_load_LOOKUP_RATING_SME_PROFLIAB  
	19-JAN-2017		Tom Pickrell		ADD call for usp_load_LOOKUP_RISKMGT_CONTACTS
	24-JAN-2017		Kevin Broderick		Comment out OFAC table build procs due to performance issues. 
	17-JUL-2017		Carlos Goncalves	4 New EXECUTE Procedure  scripts added  to this Exec list.
											dbo.usp_load_LOOKUP_POLICY_ENVST
											dbo.usp_load_LOOKUP_POLICY_ENVST_FACILITY
											dbo.usp_load_LOOKUP_POLICY_ENVST_TANK
											dbo.usp_load_LOOKUP_POLICY_ENVEL
	04-SEP-2017		Russell Ines		Added EDW_PREPROD.dbo.usp_load_LOOKUP_CLAIM_NOTES
	09-jan-2018		Paul Creedon		Added EDW_PREPROD.dbo.usp_load_LOOKUP_TIRS_DIARY
	19-mar-2018		Paul Creedon		Added EDW_PREPROD.dbo.usp_load_LOOKUP_TIRS_DIARY_INT
	19-mar-2018		Kevin Broderick		SD-34022 issue with AD lookup table
	23-JUL-2018		Tom Pickrell		ADD EXECUTE PROC usp_load_LOOKUP_POLICY_AWCYBER
	24-JAN-2019		Robert Mc Gonigle	ADD EXECUTE PROC usp_load_Lookup_WEBSURE_Payment_Ledger											14-	FEB-2019		Robert Mc Gonigle	ADD EXECUTE PROC dbo.usp_load_TYPE_OF_ELECTRONIC_PLACEMENT_METHOD, usp_load_LOOKUP_CLIENT_CLASSIFICATION_TYPE
	26-FEB-2019		Tom Pickrell		Remove Procede lookups from this proc and run separately
	20-AUG-2019		CDA			ADD EXEC for dbo.usp_load_LOOKUP_DRAGON_POLICY_AORTA_DATA and dbo.usp_load_LOOKUP_DRAGON_CLEARANCE_SERVICE_INFO
	23-AUG-2019		CDA			ADD EXEC for dbo.usp_load_LOOKUP_DRAGON_POLICY_DBAWC_CONTRACTS
	28-AUG-2019		Dave Chakraborty	ADDed EXEC dbo.usp_load_LOOKUP_DRAGON_PROJECT_POLICY
	28-AUG-2019		Dave Chakraborty	ADDed EXEC dbo.usp_load_LOOKUP_DRAGON_PROJECT_POLICY_ADDRESS
	23-Sept-2019		CDA			Add EXEC dbo.LOOKUP_DRAGON_POLICY_DBA_AUDIT
	25-Sept-2019		CDA			Add EXEC dbo.LOOKUP_DRAGON_POLICY_KY_SURCHARGE
	01-Oct-2019		CDA			Add EXECs for LICENSEE tables (7)
	14-Jan-2020		Tom Pickrell		Remove call of usp_load_Lookup_WEBSURE_Payment_Ledger from proc as moved to earlier in the build
	30-Mar-2020      	Jerry Fernandez		Add EXEC usp_load_LOOKUP_PROCEDE_RI_Certificate
	11/13/2020		CDA					add exec EDW_PREPROD.dbo.usp_load_LOOKUP_DRAGON_POLICY_IMVPD_YARDS_VEHICLES
	11/16/2020		CDA					add exec usp_load_LOOKUP_DRAGON_AR_AGEDIN
	2021-02-09		Gray E				Add loss run lookup table to relieve the Cognos and EDW servers 
	29-JUL-2021		Tom Pickrell		move usp_load_LOOKUP_LOSS_RUN to usp_STG_EDW_Reference_Dimensions proc to run before audit
	08/18/2021		Pavan Modem 		Remove LOOKUP_DRAGON_POLICY_DOBROAD as it is moved to [Dragon].[usp_load_Policy]
	11/08/2021		CDA 				Add exec dbo.usp_load_LOOKUP_PD_PRODUCT
	08/03/2022      Robert Chamberlain  Remove EXEC EDW_PREPROD.[dbo].[usp_load_LOOKUP_POLICY_DOPRIV], moved to ssis.usp_STG_EDW_Reference_Dimensions
	11/28/2022      Robert Chamberlain  Adding EDW_Staging.dbo.usp_load_STG_BRANCH_DETAILS
	12/12/2022		SKulkarni			Added EDW_PREPROD.dbo.usp_load_LOOKUP_DRAGON_POLICY_ENVPEP
	01/02/2024		Tom Pickrell		move usp_load_STG_BRANCH_DETAILS to usp_STG_EDW_Reference_Dimensions proc to run before audit to avoid report blocks
	************************************************************************************************************************************************************************/
	
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED
	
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
		SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
			+ OBJECT_NAME(@@PROCID)
		SET @vn_rows_processed = 0
		SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

				EXEC AW_EDW.legacy.usp_load_last_allocation_dates;
				EXEC AW_EDW.legacy.usp_load_broker_lookup_tables;
				EXEC AW_EDW.legacy.usp_load_underwriters;
				EXEC AW_EDW.legacy.usp_load_underwriting_assistants;
				EXEC AW_EDW.legacy.usp_load_insurers;
				EXEC AW_EDW.legacy.usp_load_product_departments;
				EXEC AW_EDW.legacy.usp_load_reassureds;
				EXEC AW_EDW.legacy.usp_load_business_renewals;
				EXEC AW_EDW.legacy.usp_load_assumed_direct;
				EXEC AW_EDW.legacy.usp_load_account_codes;
				EXEC AW_EDW.legacy.usp_load_name_involvements;
				EXEC AW_EDW.legacy.usp_load_journal_numbers;

				EXEC edw_preprod.dbo.usp_load_LOOKUP_FINEOS_CLAIM_INFORMATION;
				EXEC edw_preprod.dbo.usp_load_LOOKUP_FINEOS_CLAIM_TASKS;
				EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_CEDED_POLICY_NAME_NUMBER_TYPE;
				EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_ADMITTED;
				EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_DRAGON_MARKETCAP;
				EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_PROPERTY_ATTACHMENTS;
				EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_CASUALTY_LIMITS;
				EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_PROPERTY_PERILS;
				EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_US_CLAIM_METRICS;
				EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_DRAGON_IVOS_USERS;
				EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_RISKMGT_BASE;
				EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_RISKMGT_SER;
				EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_RISKMGT_RENTPURCH;
				EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_RISKMGT_CONTACTS;
				EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_RISKMGT_KB;
				EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_DBA;
				EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_DBA_EMPLOYEE_CONC;
				EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_DBA_EXPOSURE_RATING;
				EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_DBA_LOCATIONS_SITES;
				EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_DBA_PREMIUMS;
				EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_DBA_REMUNERATION;
				EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_DRAGON_PROPERTY_SURPLUS_LINES;
				EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_DRAGON_UNDERLYING_LAYERS;
				EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_ELTO_GENIUS;
				EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_ELTO_OB;
				EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_ELTO;
				
				--new tirs diary lookup added 9-jan-2018
				EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_TIRS_DIARY
				--new tirs diary lookup added 13-mar-2018
				EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_TIRS_DIARY_INT
        
				-- New Policy Lookup Table Load List added on 22/06/2015

				EXEC EDW_PREPROD.[dbo].[usp_load_LOOKUP_POLICY_ACO];
				EXEC EDW_PREPROD.[dbo].[usp_load_LOOKUP_POLICY_ACO_MED];
				EXEC EDW_PREPROD.[dbo].[usp_load_LOOKUP_POLICY_ACO_TECH];
				EXEC EDW_PREPROD.[dbo].[usp_load_LOOKUP_POLICY_ALTERIS_WATER];
				EXEC EDW_PREPROD.[dbo].[usp_load_LOOKUP_POLICY_ALTERIS_WINE];
				EXEC EDW_PREPROD.[dbo].[usp_load_LOOKUP_POLICY_IMEF];
				EXEC EDW_PREPROD.[dbo].[usp_load_LOOKUP_POLICY_IMMBP];
				EXEC EDW_PREPROD.[dbo].[usp_load_LOOKUP_POLICY_IMMEF];
				EXEC EDW_PREPROD.[dbo].[usp_load_LOOKUP_POLICY_IMMTC];
				EXEC EDW_PREPROD.[dbo].[usp_load_LOOKUP_POLICY_IMPKG];
				EXEC EDW_PREPROD.[dbo].[usp_load_LOOKUP_POLICY_IMSPF];
				EXEC EDW_PREPROD.[dbo].[usp_load_LOOKUP_POLICY_IMVPD];
				EXEC EDW_PREPROD.[dbo].[usp_load_LOOKUP_POLICY_SME_LIMITS];
				EXEC EDW_PREPROD.[dbo].[usp_load_LOOKUP_POLICY_VENTURE_COUNTRYCLUB];
				EXEC EDW_PREPROD.[dbo].[usp_load_LOOKUP_POLICY_VENTURECONSTRUCTION];

				-- New Policy Lookup Inserts added on 24-Jun-2015

--				EXEC EDW_PREPROD.[dbo].[usp_load_LOOKUP_POLICY_DOBROAD];
				EXEC EDW_PREPROD.[dbo].[usp_load_LOOKUP_POLICY_DOHEALTH];
				--EXEC EDW_PREPROD.[dbo].[usp_load_LOOKUP_POLICY_DOPRIV];
				EXEC EDW_PREPROD.[dbo].[usp_load_LOOKUP_POLICY_ENVCPP];
				EXEC EDW_PREPROD.[dbo].[usp_load_LOOKUP_POLICY_FI_BLENDED_EXCESS];
				EXEC EDW_PREPROD.[dbo].[usp_load_LOOKUP_POLICY_FIDUCIARY_LIAB];
				EXEC EDW_PREPROD.[dbo].[usp_load_LOOKUP_POLICY_FORCEFIELD];

				--10 New Policy Lookup Inserts added on 26-Jun-2015

				EXEC EDW_PREPROD.[dbo].usp_load_LOOKUP_POLICY_BPL;
				EXEC EDW_PREPROD.[dbo].usp_load_LOOKUP_POLICY_HARTAN;
				EXEC EDW_PREPROD.[dbo].usp_load_LOOKUP_POLICY_HCC;
				EXEC EDW_PREPROD.[dbo].usp_load_LOOKUP_POLICY_IAEO;
				EXEC EDW_PREPROD.[dbo].usp_load_LOOKUP_POLICY_IAEO_2;
				EXEC EDW_PREPROD.[dbo].usp_load_LOOKUP_POLICY_IAEO_BUSINESS_PLACED;
				EXEC EDW_PREPROD.[dbo].usp_load_LOOKUP_POLICY_ICPL;
				EXEC EDW_PREPROD.[dbo].usp_load_LOOKUP_POLICY_INSCO;
				EXEC EDW_PREPROD.[dbo].usp_load_LOOKUP_POLICY_INVCO;
				EXEC EDW_PREPROD.[dbo].usp_load_LOOKUP_POLICY_MCEO;

				--11 New Policy Lookup Inserts added on 30-Jun-2015
	
				EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_CRLI;
				EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_MEDIA;
				EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_MEDICAL_BILLERS;
				EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_MMASC;
				EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_MMMF;
				EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_MMPG;
				EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_MMPI;
				EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_MMPKG;
				EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_MMSC;
				EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_MMU;
				EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_MMUC

  				--10 New Policy Lookup Inserts added on 01-July-2015  

				EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_CRUMP;
				EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_MACR;
				EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_MALPT;
				EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_MARINE_GL;
				EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_MARW;
				EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_MATOL;
				EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_MGMTLIAB;
				EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_MGMTLIAB_DO;
				EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_MGMTLIAB_EPL;
				EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_MGMTLIAB_FIDUCIARY;

  				--10 New Policy Lookup Inserts added on 13-July-2015 

				EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_APA_INSURED;
				EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_APA_PSYCH;
				EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_COVERED_FACILITIES;
				EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_MPL;
				EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_PEL;
				EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_PRIMARY_AUTO;
				EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_RCO;
				EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_SHORT_LINE_RR;
				EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_SPPL;
				EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_TECHEO;

  				--10 New Policy Lookup Inserts added on 16-July-2015 

				EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_KB_MMLTC;
				EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_LOBS_WRITTEN;
				EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_LPL_STD_AOP;
				EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_LPL_STD_CLAIMSCIRCUM;
				EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_LPL_STD_CLAIMSDETAIL;
				EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_LPL_STD_COVERAGE;
				EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_LPL_STD_LOCATIONS;
				EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_LPL_STD_RATE_FACTOR;
				EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_LPL_STD_TOP5CLIENTS;
				EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_PGU_POLICE;
				EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_PGU_PUBLICOFFICIALS;
				EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_PGU_SCHOOLS;


				-- 29 New Policy Lookup Inserts added on 22-July-2015

				EXEC  EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_LPL_AREA_OF_PRACTICE ;
				EXEC  EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_LPL_STANDARD ;
				EXEC  EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_MGMTLIAB_ALLEGATIONS ;
				EXEC  EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_MGMTLIAB_CLAIMS_MADE ;
				EXEC  EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_MGMTLIAB_CNGE_MGMT ;
				EXEC  EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_MGMTLIAB_DB_CB_INFO ;
				EXEC  EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_MGMTLIAB_DELINQUENT ;
				EXEC  EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_MGMTLIAB_DO_FACTOR ;
				EXEC  EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_MGMTLIAB_DOWNSIZING ;
				EXEC  EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_MGMTLIAB_EDUCATE ;
				EXEC  EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_MGMTLIAB_EPL_FACTOR ;
				EXEC  EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_MGMTLIAB_EXTERNAL_JV ;
				EXEC  EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_MGMTLIAB_FID_PLANS ;
				EXEC  EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_MGMTLIAB_FIN_RESTRUC ;
				EXEC  EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_MGMTLIAB_FPL_FACTOR ;
				EXEC  EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_MGMTLIAB_FUTURE_CLMS ;
				EXEC  EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_MGMTLIAB_JV_ENTITY ;
				EXEC  EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_MGMTLIAB_JV_PARTNERS ;
				EXEC  EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_MGMTLIAB_LITIGATION ;
				EXEC  EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_MGMTLIAB_MERGER_ACQ ;
				EXEC  EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_MGMTLIAB_MGMTLIAB ;
				EXEC  EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_MGMTLIAB_NONDO_5 ;
				EXEC  EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_MGMTLIAB_OPS_OUT_US ;
				EXEC  EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_MGMTLIAB_PLAN_CANCEL ;
				EXEC  EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_MGMTLIAB_PRIV_PLCMNT ;
				EXEC  EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_MGMTLIAB_RATE_FACTOR ;
				EXEC  EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_MGMTLIAB_REDUCE_BEN ;
				EXEC  EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_MGMTLIAB_REG_GOV_ACT ;
				EXEC  EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_MGMTLIAB_SECURITIES ;

			-- 6 New Policy Lookup Inserts added on 28-July-2015

				EXEC  EDW_PREPROD.dbo.usp_load_LOOKUP_DRAGON_POLICY;
				EXEC  EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_FILLINS;
				EXEC  EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_FILLINS_LIST;
				EXEC  EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_FILLINS_TABLE;
				EXEC  EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_SPPL_COVERAGES;
				EXEC  EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_SPPL_COVERAGES2; 

			-- 1 new lookup 18-Aug-2015 
				EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_AWW_CONSOLIDATEDINVOICE; 

			-- 9 new Lookup Inserts added 20-Aug-2015


				EXEC  EDW_PREPROD.dbo.usp_load_LOOKUP_ALTERIS_WATER_IMP;
				EXEC  EDW_PREPROD.dbo.usp_load_LOOKUP_ALTERIS_WINE_IMP;
				EXEC  EDW_PREPROD.dbo.usp_load_LOOKUP_APA_INSURED_IMP;
				EXEC  EDW_PREPROD.dbo.usp_load_LOOKUP_APA_PSY_IMP;
				EXEC  EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_FORMS;
				EXEC  EDW_PREPROD.dbo.usp_load_LOOKUP_SURETY_COLLATERAL;
				EXEC  EDW_PREPROD.dbo.usp_load_LOOKUP_SURETY_COLLATERAL_USED;
	
			-- 7 New Procedures added for Lookup Table Inserts 


				EXEC  EDW_PREPROD.dbo.usp_load_LOOKUP_DRAGON_POLICY_AORTA_LIMIT_MAP;
				EXEC  EDW_PREPROD.dbo.usp_load_LOOKUP_DRAGON_POLICY_AORTA_OCURRENCE;
				EXEC  EDW_PREPROD.dbo.usp_load_LOOKUP_DRAGON_POLICY_MGMTLIAB_CB_TO_DB;
				EXEC  EDW_PREPROD.dbo.usp_load_LOOKUP_DRAGON_POLICY_MGMTLIAB_CONDO;
				EXEC  EDW_PREPROD.dbo.usp_load_LOOKUP_DRAGON_POLICY_MGMTLIAB_NONACT_5_DO;
				EXEC  EDW_PREPROD.dbo.usp_load_LOOKUP_DRAGON_DW_QUOTE;
				EXEC  EDW_PREPROD.dbo.usp_load_LOOKUP_DRAGON_SUBMISSION_ACTIVITY_LOG;

			-- 1 New Procedure Execution added for Lookup Table LOOKUP_POLICY_PRODRECALL

				EXEC  EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_PRODRECALL;

			-- 2 New   Procedures added -- 12/18/2015

				EXEC  EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_DO_SUBLIMIT_COV;
				EXEC  EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_SMEPKG;

			
			-- 4 New   Procedures added -- 12/22/2015

				EXEC  EDW_PREPROD.dbo.usp_load_LOOKUP_ALTERIS_FIREPLUS_IMP;
				EXEC  EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_ALTERIS_FIREPLUS;
				EXEC  EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_LEGEXP;
				EXEC  EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_TRADECREDIT;

			
			-- 2 New   Procedures added -- 01/19/2016

				EXEC  EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_TRADECREDIT_BUYER;
				EXEC  EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_TRADECREDIT_COUNTRY;

			
			-- 3 New   Procedures  added -- 03/16/2016
				EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_RPG;
				EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_RPG_AL;
				EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_RPG_GL;

			--  2 New Procedures added  -- 04/05/2016
				EXEC EDW_PREPROD.[dbo].[usp_load_LOOKUP_POLICY_FRAMEWRX];
				EXEC EDW_PREPROD.[dbo].[usp_load_LOOKUP_POLICY_FRAMEWRX_VENDOR];


			-- 1 new procedure code added --05-10-2016
				EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_MEDICAL;

			-- 9 new procedure execution code added --05/23/2016

			EXEC  EDW_PREPROD.dbo.usp_load_LOOKUP_RATING_1TOM;
			EXEC  EDW_PREPROD.dbo.usp_load_LOOKUP_RATING_SMEPKG;
			EXEC  EDW_PREPROD.dbo.usp_load_LOOKUP_RATING_SMEPKG_CLL;
			EXEC  EDW_PREPROD.dbo.usp_load_LOOKUP_RATING_SMEPKG_DO;
			EXEC  EDW_PREPROD.dbo.usp_load_LOOKUP_RATING_SMEPKG_ED;
			EXEC  EDW_PREPROD.dbo.usp_load_LOOKUP_RATING_SMEPKG_EPL;
			EXEC  EDW_PREPROD.dbo.usp_load_LOOKUP_RATING_SMEPKG_KRE;
			EXEC  EDW_PREPROD.dbo.usp_load_LOOKUP_RATING_SMEPKG_PTL;
			EXEC  EDW_PREPROD.dbo.usp_load_LOOKUP_RATING_SMEEO;

			-- 5 new procedure execution code added --06/10/2016	
			
			EXEC  EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_DBA_CLASSIFICATION;
			EXEC  EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_DBA_FGL_EXPOSURE;
			EXEC  EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_DBA_FVWC_EXPOSURE;
			EXEC  EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_DBA_FVWC_MARITIME;
			EXEC  EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_FOREIGN_CASUALTY;
			
			-- 28/11/2016  Robert Mc Gonigle AccuRev 3066. INC0285841, CCB #7845.
			EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_QUOTE_DATES;

			
			--16-Dec-2016  Edwin I. IssueId:3116

			EXEC  EDW_PREPROD.dbo.usp_Load_Lookup_SuretyReport_Tables;

			--22 - Dec - 2016

			EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_RATING_SME_PROFLIAB;

			-- 4 new procedure execution code added -- CG 17-JUL-2017
			
			EXEC  EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_ENVST;
			EXEC  EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_ENVST_FACILITY;
			EXEC  EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_ENVST_TANK;
			EXEC  EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_ENVEL;
			EXEC  EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_AWCYBER;

			--Added 20-AUG-2019	CDA
			EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_DRAGON_POLICY_AORTA_DATA; 
			EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_DRAGON_CLEARANCE_SERVICE_INFO;
			--Added 23-AUG-2019	CDA
			EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_DRAGON_POLICY_DBAWC_CONTRACTS; 
			--Added 29-AUG-2019	DAVE C
			EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_DRAGON_PROJECT_POLICY;
			EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_DRAGON_PROJECT_POLICY_ADDRESS;
			--Added 23-Sept-2019 CDA
			EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_DRAGON_POLICY_DBA_AUDIT;
			--Added 25-Sept-2019 CDA
			EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_DRAGON_POLICY_KY_SURCHARGE;
			--Added 10/01/2019 CDA
			EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_DRAGON_LICENSEE;
			EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_DRAGON_LICENSEE_APPOINTMENT;
			EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_DRAGON_LICENSEE_EMPLOYMENT;
			EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_DRAGON_LICENSEE_LICENSE;
			EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_DRAGON_LICENSEE_LOA;
			EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_DRAGON_LICENSEE_PROFILE;
			EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_DRAGON_LICENSEE_PROFILE_ADDR;
			-- Added PROCEDE_RI_CERTIFICATE which contains RI Invoice details
			EXEC EDW_PREPROD.[dbo].[usp_load_LOOKUP_PROCEDE_RI_CERTIFICATE];
			--Added 11/13/2020 CDA
			EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_DRAGON_POLICY_IMVPD_YARDS_VEHICLES;
			--Added 11/16/2020 CDA
			EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_DRAGON_AR_AGEDIN;

			EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_PD_PRODUCT;

			--Added 12/12/2022 SuKulkarni
			EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_DRAGON_POLICY_ENVPEP;
			
			EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_ACTUARIAL_RATE_MONITOR;

    	BEGIN TRY 

        BEGIN TRANSACTION 
		
		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = 0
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


