-- Database: SRC_SF
-- Schema: SSIS
-- Procedure: usp_CRM_Policies


CREATE PROCEDURE [SSIS].[usp_CRM_Policies]
AS
    BEGIN

/**********************************************************************************************************
* SP Name:usp_CRM_Policies
* Parameters: None
*			
*  
* Purpose:	Conversion SP for  \\awchpdw02\d$\CRM\03_CRM_POLICIES.sql
			* Created By: rmotiani
* Created On: 08/24/2009
* Modified by:

4/30/12 - RMM - added missing stats
5/9/12 - rmm added new index
11/26/12 - tap Update proc for subid >= 1000000
1/30/13 - move index creation of idx_sf_crm_policies_PREMIUMUSD on EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING to post build proc
18-Mar-2015 - add cleanup for policies causing issues because of duplicates
04-Aug-2016 - remove Lloyds exclusion
17-Aug-2016 - add cleanup for additional policy with duplicate
7-May-2018 - Filter out Websure, Premium and FirstGen policies
2018-10-24	Filter out Vault policies
*********************************************************************************************************/


        SET NOCOUNT ON;

        DECLARE @vsPrintMessage NVARCHAR(2000)= '';

        BEGIN TRY


            EXEC ETL.audit.log_isql_etl_start @ps_table_name = 'SSIS.usp_CRM_Policies';

            IF NOT EXISTS ( SELECT  *
                            FROM    [SRC_DRW_DB].dbo.sysindexes
                            WHERE   name = 'ix_sf_crm_policies'
                                    AND id = OBJECT_ID('[SRC_DRW_DB].[dbo].[V_EDW_SUBMISSION_FULL_WITH_CDC]') )
                BEGIN
                    CREATE NONCLUSTERED INDEX ix_sf_crm_policies ON [SRC_DRW_DB].[dbo].[V_EDW_SUBMISSION_FULL_WITH_CDC] ([LASTUPDATEDATE]) INCLUDE ([SUBID],[SUBPOLICYNO]);
                END;

            IF NOT EXISTS ( SELECT  *
                            FROM    [SRC_GENIUS_DB].dbo.sysindexes
                            WHERE   name = 'ix_sf_crm_policies'
                                    AND id = OBJECT_ID('[SRC_GENIUS_DB].[dbo].[ZKFADF00_ClaimMaster]') )
                BEGIN
                    CREATE NONCLUSTERED INDEX ix_sf_crm_policies ON [SRC_GENIUS_DB].[dbo].[ZKFADF00_ClaimMaster] ([FAFADA]) INCLUDE ([FAFANU],[FAFASE]);
                END;

            IF NOT EXISTS ( SELECT  *
                            FROM    SRC_SF.dbo.sysindexes
                            WHERE   name = 'ix_sf_crm_policies'
                                    AND id = OBJECT_ID('SRC_SF.[dbo].[Opportunity]') )
                BEGIN
                    CREATE NONCLUSTERED INDEX ix_sf_crm_policies ON SRC_SF.[dbo].[Opportunity] ([Inception_Date__c]) INCLUDE ([Amount],[Genius_ID__c],[Product_Line__c]);
                END;

            SET @vsPrintMessage = 'CRM...Drop tables...';
            IF EXISTS ( SELECT  *
                        FROM    EDW_Staging.dbo.sysobjects
                        WHERE   name = 'MAP_CRM_POLICY_CDC' )
                DROP TABLE EDW_Staging.dbo.MAP_CRM_POLICY_CDC;


            SET @vsPrintMessage = 'CRM...create pol CDC table...';
            SELECT DISTINCT
                    MEMANU ,
                    MEMASE ,
                    MEEDNO ,
                    MEMATI ,
                    MEPORF
            INTO    EDW_Staging.dbo.MAP_CRM_POLICY_CDC
            FROM    ( SELECT    MAMANU AS MEMANU ,
                                MAMASE AS MEMASE ,
                                MAMAEO AS MEEDNO ,
                                MAMATI AS MEMATI ,
                                MAPORF AS MEPORF
                      FROM      SRC_GENIUS_DB.dbo.ZUMADF00_Master
                      WHERE     MAMANU + MAMASE IN (
                                SELECT  MAMANU + MAMASE
                                FROM    SRC_GENIUS_DB.dbo.GENZUMACHG
                                WHERE   COLLECTIONDATE >= DATEADD(DAY, -7,
                                                              GETDATE()) )
                    ) pol;

            IF EXISTS ( SELECT  *
                        FROM    EDW_Staging.dbo.sysobjects
                        WHERE   name = 'MAP_CRM_CDC_tmp1' )
                DROP TABLE EDW_Staging.dbo.MAP_CRM_CDC_tmp1;

            IF EXISTS ( SELECT  *
                        FROM    EDW_Staging.dbo.sysobjects
                        WHERE   name = 'MAP_CRM_CDC_tmp2' )
                DROP TABLE EDW_Staging.dbo.MAP_CRM_CDC_tmp2;

            IF EXISTS ( SELECT  *
                        FROM    EDW_Staging.dbo.sysobjects
                        WHERE   name = 'MAP_CRM_CDC_tmp3' )
                DROP TABLE EDW_Staging.dbo.MAP_CRM_CDC_tmp3;

            IF EXISTS ( SELECT  *
                        FROM    EDW_Staging.dbo.sysobjects
                        WHERE   name = 'MAP_CRM_CDC_tmp4' )
                DROP TABLE EDW_Staging.dbo.MAP_CRM_CDC_tmp4;

--if exists (select * from edw_staging.dbo.sysobjects where name = 'MAP_CRM_CDC_tmp5')
--drop table edw_staging.dbo.MAP_CRM_CDC_tmp5

            TRUNCATE TABLE EDW_Staging.dbo.MAP_CRM_CDC_tmp5;
-- select * from edw_staging.dbo.MAP_CRM_CDC_tmp5



            SELECT DISTINCT
                    FAFANU + FAFASE AS policycode ,
                    MAPORF AS PolicyNumber
            INTO    EDW_Staging.dbo.MAP_CRM_CDC_tmp1
            FROM    SRC_GENIUS_DB.dbo.ZKFADF00_ClaimMaster zkfa
                    INNER JOIN SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma ON zuma.MAMANU = zkfa.FAFANU
                                                              AND zuma.MAMASE = zkfa.FAFASE
            WHERE   FAFADA >= '10' + RIGHT(CONVERT(VARCHAR(4), YEAR(GETDATE())),
                                           1)
                    + CASE WHEN MONTH(GETDATE()) < 10 THEN '0'
                           ELSE ''
                      END + LEFT(CONVERT(VARCHAR(2), MONTH(GETDATE())), 2)
                    + '01';



            SELECT DISTINCT
                    FAFANU + FAFASE AS policycode ,
                    MAPORF AS PolicyNumber
            INTO    EDW_Staging.dbo.MAP_CRM_CDC_tmp2
            FROM    SRC_GENIUS_DB.dbo.ZKG0DF00_ClaimTransHeader zkg0
                    INNER JOIN SRC_GENIUS_DB.dbo.ZKFADF00_ClaimMaster zkfa ON zkfa.FAFANO = zkg0.G0FANO
                    INNER JOIN SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma ON zuma.MAMANU = zkfa.FAFANU
                                                              AND zuma.MAMASE = zkfa.FAFASE
            WHERE   G0F3TD >= '10' + RIGHT(CONVERT(VARCHAR(4), YEAR(GETDATE())),
                                           1)
                    + CASE WHEN MONTH(GETDATE()) < 10 THEN '0'
                           ELSE ''
                      END + LEFT(CONVERT(VARCHAR(2), MONTH(GETDATE())), 2)
                    + '01';

-- darwin data
            SELECT  PolicyCode = CAST(CASE WHEN LEN(SUBID) < 6
                                           THEN REPLICATE('0', 6 - LEN(SUBID))
                                                + SUBID
                                           ELSE SUBID
                                      END AS VARCHAR(50)) ,
                    PolicyNumber = CAST(CASE WHEN LEN(SUBID) < 6
                                             THEN ISNULL(SUBPOLICYNO,
                                                         REPLICATE('0',
                                                              6 - LEN(SUBID))
                                                         + SUBID) + '/'
                                                  + REPLICATE('0',
                                                              6 - LEN(SUBID))
                                                  + SUBID
                                             ELSE ISNULL(SUBPOLICYNO, SUBID)
                                                  + '/' + SUBID
                                        END AS VARCHAR(50))
            INTO    EDW_Staging.dbo.MAP_CRM_CDC_tmp3
            FROM    SRC_DRW_DB.dbo.V_EDW_SUBMISSION_FULL_WITH_CDC
            WHERE   CONVERT(DATETIME, LASTUPDATEDATE) >= DATEADD(DAY, -5,
                                                              GETDATE());

            SELECT  PolicyCode = CAST(CASE WHEN LEN(SUBID) < 6
                                           THEN REPLICATE('0', 6 - LEN(SUBID))
                                                + SUBID
                                           ELSE SUBID
                                      END AS VARCHAR(50)) ,
                    PolicyNumber = CAST(CASE WHEN LEN(SUBID) < 6
                                             THEN ISNULL(POLICY_NUMBER,
                                                         REPLICATE('0',
                                                              6 - LEN(SUBID))
                                                         + SUBID) + '/'
                                                  + REPLICATE('0',
                                                              6 - LEN(SUBID))
                                                  + SUBID
                                             ELSE ISNULL(POLICY_NUMBER, SUBID)
                                                  + '/' + SUBID
                                        END AS VARCHAR(50))
            INTO    EDW_Staging.dbo.MAP_CRM_CDC_tmp4
            FROM    SRC_DRW_DB.dbo.V_EDW_CLAIM_MASTER
            WHERE   CONVERT(DATETIME, ADD_DATE) >= DATEADD(DAY, -5, GETDATE());


            INSERT  EDW_Staging.dbo.MAP_CRM_CDC_tmp5
                    ( policy_number
                    )
                    SELECT  t1.PLCY_NBR AS [PolicyCode]--, null as PolicyNumber
                    FROM    ( SELECT    PLCY_NBR ,
                                        INCEPT__1 ,
                                        PLCY_PROD_DEPT_NAME ,
                                        ISNULL(SUM(rs.PREMIUMUSD), 0) AS premUSD
                              FROM      EDW_PREPROD.dbo.MAP_POLICY_DIRECT pp
                                        LEFT OUTER JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs ON rs.DIRECT_MSTR_PLCY_OID = pp.BE_ID
                              WHERE     EXP__1 > '12/31/2010'
                                        AND PLCY_PROD_DEPT_NAME NOT IN (
                                        'iBind', 'Program Business', 'SME' )
                                        --AND BRANCH_NAME <> 'AWAC Lloyds London'
                                        AND ( UW_LAST_NM NOT LIKE '%fantuzzi%'
                                              AND PLCY_PROD_DEPT_NAME <> 'Professional Lines'
                                            )
                                        AND PLCY_NBR NOT LIKE 'CLM%'
                                        AND BRCH_GRP_NAME <> 'Asia'
                                        and policy_source not in ('WEBSURE','PREMIUM','FIRSTGEN','VAULT')
                              GROUP BY  PLCY_NBR ,
                                        INCEPT__1 ,
                                        PLCY_PROD_DEPT_NAME
                            ) t1
                            LEFT OUTER JOIN ( SELECT    Genius_ID__c ,
                                                        Inception_Date__c ,
                                                        Product_Line__c ,
                                                        Amount
                                              FROM      SRC_SF.dbo.Opportunity
                                              WHERE     Expiry_Date__c > '12/31/2010'
                                            ) t0 ON t1.PLCY_NBR = t0.Genius_ID__c COLLATE DATABASE_DEFAULT
                    WHERE   t0.Genius_ID__c IS NULL
                            OR t1.PLCY_PROD_DEPT_NAME <> t0.Product_Line__c COLLATE DATABASE_DEFAULT
                            OR t0.Amount <> t1.premUSD;




            SET @vsPrintMessage = 'CRM...create clm CDC table...';
-- claims table
            IF EXISTS ( SELECT  *
                        FROM    EDW_Staging.dbo.sysobjects
                        WHERE   name = 'MAP_CRM_CLM_CDC' )
                DROP TABLE EDW_Staging.dbo.MAP_CRM_CLM_CDC;


            SELECT DISTINCT
                    t1.policycode ,
                    t1.policynumber
            INTO    EDW_Staging.dbo.MAP_CRM_CLM_CDC
            FROM    ( SELECT    policycode ,
                                PolicyNumber
                      FROM      EDW_Staging.dbo.MAP_CRM_CDC_tmp1
                      UNION ALL
                      SELECT    policycode ,
                                PolicyNumber
                      FROM      EDW_Staging.dbo.MAP_CRM_CDC_tmp2
                      UNION ALL
                      SELECT    policycode ,
                                PolicyNumber
                      FROM      EDW_Staging.dbo.MAP_CRM_CDC_tmp3
                      UNION ALL
                      SELECT    policycode ,
                                PolicyNumber
                      FROM      EDW_Staging.dbo.MAP_CRM_CDC_tmp4
                      UNION ALL
                      SELECT    '' ,
                                policy_number COLLATE DATABASE_DEFAULT AS PolicyNumber
                      FROM      EDW_Staging.dbo.MAP_CRM_CDC_tmp5
                    ) t1;



-- combined table
            IF EXISTS ( SELECT  *
                        FROM    EDW_Staging.dbo.sysobjects
                        WHERE   name = 'MAP_CRM_POLCLM_CDC' )
                DROP TABLE EDW_Staging.dbo.MAP_CRM_POLCLM_CDC;


            SELECT DISTINCT
                    policynumber ,
                    leftpolnumber
            INTO    EDW_Staging.dbo.MAP_CRM_POLCLM_CDC
            FROM    ( SELECT DISTINCT
                                meporf AS policynumber ,
                                '' AS leftpolnumber
                      FROM      EDW_Staging.dbo.MAP_CRM_POLICY_CDC
                      UNION ALL
                      SELECT    '' AS policynumber ,
                                LEFT(policynumber, 7) AS leftpolnumber
                      FROM      EDW_Staging.dbo.MAP_CRM_CLM_CDC
                    ) t1;


            SET @vsPrintMessage = 'CRM...POL table base...';
            IF EXISTS ( SELECT  *
                        FROM    EDW_PREPROD.dbo.sysobjects
                        WHERE   name = 'tmp_LOOKUP_CRM_POL00_BASE' )
                DROP TABLE EDW_PREPROD.dbo.tmp_LOOKUP_CRM_POL00_BASE;



            SELECT DISTINCT
                    pol.PLCY_NBR AS Policy_Number ,
                    pol.PLCY_NAME AS Policy_Name ,
                    pol.INCEPT__1 AS Inception_Date ,
                    pol.EXP__1 AS Expiry_Date ,
                    pol.PLCY_STAT_NAME AS Policy_Status ,
                    pol.ASSRD_NAME AS Assured_Name ,
                    pol.ASSRD_CD AS Assured_Code ,
                    pol.BRKR_NAME AS Broker_Name ,
                    pol.BRKR_CD AS Broker_Code ,
                    pol.BRCH_GRP_NAME AS Branch_Group ,
                    pol.BRANCH_NAME AS Branch ,
                    pol.PLCY_PROD_DEPT_NAME AS Product_Department_Name ,
                    pol.PLCY_LOB_NAME AS LOB ,
                    pol.INSRD_NAME AS Insurer_Name ,
                    pol.UW_NAME AS UW_Name ,
                    pol.PLCY_REC_TYPE_NAME AS Policy_Record_Type ,
                    PROD_NAME ,
                    PROD_CD ,
                    ISNULL(attp.US_BUSINESS_TYPE, 'Uncoded') AS US_Business_Type
            INTO    EDW_PREPROD.dbo.tmp_LOOKUP_CRM_POL00_BASE
            FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT pol
                    INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW attp ON attp.MSTR_PLCY_CD = pol.MSTR_PLCY_CD
            WHERE   pol.INWD_OTWD_CD IN ( '1', '-9999' )
                    and pol.policy_source not in ('WEBSURE','PREMIUM','FIRSTGEN','VAULT')
                    AND pol.END_DATE = '12/31/9999'
                    AND pol.EXP__1 >= GETDATE(); 

            CREATE STATISTICS missing_stat ON [EDW_PREPROD].[dbo].[tmp_LOOKUP_CRM_POL00_BASE] ( Policy_Number, Policy_Status, Product_Department_Name, UW_Name);




-- POL 01. Claims Count
            SET @vsPrintMessage = 'CRM...POL table clms...';
            IF EXISTS ( SELECT  *
                        FROM    EDW_PREPROD.dbo.sysobjects
                        WHERE   name = 'tmp_LOOKUP_CRM_POL01_CLMS_COUNT' )
                DROP TABLE EDW_PREPROD.dbo.tmp_LOOKUP_CRM_POL01_CLMS_COUNT;


            SELECT  pol.PLCY_NBR AS Policy_Number ,
                    COUNT_BIG(DISTINCT clm.CLM_MSTR_REF) AS Claims_Count
            INTO    EDW_PREPROD.dbo.tmp_LOOKUP_CRM_POL01_CLMS_COUNT
            FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT pol ,
                    EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW sd ,
                    EDW_PREPROD.dbo.ATT_COV_EDW cov ,
                    EDW_PREPROD.dbo.MAP_CLM_EDW clm
            WHERE   pol.PLCY_SECT_DET = sd.BE_ID
                    AND pol.COV = cov.BE_ID
                    AND clm.CLM_MSTR_REF <> '-9999'
                    AND clm.CLM_SECT <> '$NOOID'
                    AND pol.EXP__1 >= GETDATE()
                    and pol.policy_source not in ('WEBSURE','PREMIUM','FIRSTGEN','VAULT')
                    AND clm.MSTR_PLCY_PARENT = pol.BE_ID
            GROUP BY pol.PLCY_NBR;

            CREATE STATISTICS missing_stat ON [EDW_PREPROD].[dbo].[tmp_LOOKUP_CRM_POL01_CLMS_COUNT] ( Policy_Number);


-- POL 02. Claims Amt
            IF EXISTS ( SELECT  *
                        FROM    EDW_PREPROD.dbo.sysobjects
                        WHERE   name = 'tmp_LOOKUP_CRM_POL02_CLMS_AMT' )
                DROP TABLE EDW_PREPROD.dbo.tmp_LOOKUP_CRM_POL02_CLMS_AMT;


            SELECT  pol.PLCY_NBR AS Policy_Number ,
                    SUM(( rs.AUTH_CLM_PD_USD + rs.LAE_USD ) * -1) AS Gross_Loss___ALAE_Paid__USD_
            INTO    EDW_PREPROD.dbo.tmp_LOOKUP_CRM_POL02_CLMS_AMT
            FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT pol ,
                    EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW sd ,
                    EDW_PREPROD.dbo.ATT_COV_EDW cov ,
                    EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs
            WHERE   pol.INWD_OTWD_CD IN ( '1', '-9999' )
                    AND pol.PLCY_SECT_DET = sd.BE_ID
                    AND pol.COV = cov.BE_ID
                    AND pol.EXP__1 >= GETDATE() -- '10/01/2008' 
                    and pol.policy_source not in ('WEBSURE','PREMIUM','FIRSTGEN','VAULT')
                    AND pol.BE_ID = rs.DIRECT_MSTR_PLCY_OID
            GROUP BY pol.PLCY_NBR;

            CREATE STATISTICS missing_stat ON [EDW_PREPROD].[dbo].[tmp_LOOKUP_CRM_POL02_CLMS_AMT] ( Policy_Number);


-- POL 03. EST PREM
            SET @vsPrintMessage = 'CRM...POL table estprem...';
            IF EXISTS ( SELECT  *
                        FROM    EDW_PREPROD.dbo.sysobjects
                        WHERE   name = 'tmp_LOOKUP_CRM_POL03_EST_PREM' )
                DROP TABLE EDW_PREPROD.dbo.tmp_LOOKUP_CRM_POL03_EST_PREM;


            SELECT  pol.PLCY_NBR AS Policy_Number ,
                    SUM(RS_Direct_Written_Premium.WRITTEN_PREMIUM_USD) AS Written_Premium__USD_
            INTO    EDW_PREPROD.dbo.tmp_LOOKUP_CRM_POL03_EST_PREM
            FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT pol ,
                    EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW sd ,
                    EDW_PREPROD.dbo.ATT_COV_EDW cov ,
                    EDW_PREPROD.WHSUSR.RS_WRITTEN_PREMIUM RS_Direct_Written_Premium
            WHERE   pol.INWD_OTWD_CD IN ( '1', '-9999' )
                    AND pol.PLCY_SECT_DET = sd.BE_ID
                    AND pol.COV = cov.BE_ID
                    AND pol.EXP__1 >= GETDATE()
                    and pol.policy_source not in ('WEBSURE','PREMIUM','FIRSTGEN','VAULT')
                    AND RS_Direct_Written_Premium.DIRECT_MSTR_PLCY_OID = pol.BE_ID
            GROUP BY pol.PLCY_NBR;



            CREATE STATISTICS missing_stat ON [EDW_PREPROD].[dbo].[tmp_LOOKUP_CRM_POL03_EST_PREM] ( Policy_Number);



-- POL 04. Actual PREM
            SET @vsPrintMessage = 'CRM...POL table prems...';
            IF EXISTS ( SELECT  *
                        FROM    EDW_PREPROD.dbo.sysobjects
                        WHERE   name = 'tmp_LOOKUP_CRM_POL04_PREM_USD' )
                DROP TABLE EDW_PREPROD.dbo.tmp_LOOKUP_CRM_POL04_PREM_USD;



            SELECT  pol.PLCY_NBR AS Policy_Number ,
                    SUM(rs.PREMIUMUSD) AS Premium__USD_
            INTO    EDW_PREPROD.dbo.tmp_LOOKUP_CRM_POL04_PREM_USD
            FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT pol ,
                    EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW sd ,
                    EDW_PREPROD.dbo.ATT_COV_EDW cov ,
                    EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs
            WHERE   pol.INWD_OTWD_CD IN ( '1', '-9999' )
                    AND pol.PLCY_SECT_DET = sd.BE_ID
                    AND pol.COV = cov.BE_ID
                    AND pol.EXP__1 >= GETDATE()
                    and pol.policy_source not in ('WEBSURE','PREMIUM','FIRSTGEN','VAULT')
                    AND pol.BE_ID = rs.DIRECT_MSTR_PLCY_OID
            GROUP BY pol.PLCY_NBR;


            CREATE STATISTICS missing_stat ON [EDW_PREPROD].[dbo].[tmp_LOOKUP_CRM_POL04_PREM_USD] ( Policy_Number);


-- POL 05. Limits
            SET @vsPrintMessage = 'CRM...POL table limits...';
            IF EXISTS ( SELECT  *
                        FROM    EDW_PREPROD.dbo.sysobjects
                        WHERE   name = 'tmp_LOOKUP_CRM_POL05_POL_LIMITS' )
                DROP TABLE EDW_PREPROD.dbo.tmp_LOOKUP_CRM_POL05_POL_LIMITS;


            SELECT DISTINCT
                    pol.PLCY_NBR AS Policy_Number ,
                    sd.OCC_LIMIT * sd.OCC_EXCH_RT AS Occurrence_Limit__USD_ ,
                    sd.OCC_PART_OF * sd.OCC_EXCH_RT AS Occurrence_Part_Of__USD_ ,
                    sd.OCC_ATTACH * sd.OCC_EXCH_RT AS Occurrence_Attachment__USD_
            INTO    EDW_PREPROD.dbo.tmp_LOOKUP_CRM_POL05_POL_LIMITS
            FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT pol ,
                    EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW sd ,
                    EDW_PREPROD.dbo.ATT_COV_EDW cov
            WHERE   pol.INWD_OTWD_CD IN ( '1', '-9999' )
                    AND pol.PLCY_SECT_DET = sd.BE_ID
                    AND pol.COV = cov.BE_ID
                    AND pol.EXP__1 >= GETDATE()
                    and pol.policy_source not in ('WEBSURE','PREMIUM','FIRSTGEN','VAULT')
                    AND RIGHT(sd.PLCY_SECT_DET_CD, 3) = '001';

            IF EXISTS ( SELECT  *
                        FROM    EDW_PREPROD.dbo.sysobjects
                        WHERE   name = 'tmp_LOOKUP_CRM_POL05_POL_LIMITS_FINAL' )
                DROP TABLE EDW_PREPROD.dbo.tmp_LOOKUP_CRM_POL05_POL_LIMITS_FINAL;

            SELECT  Policy_Number ,
                    SUM(Occurrence_Limit__USD_) AS Occurrence_Limit__USD_ ,
                    SUM(Occurrence_Part_Of__USD_) AS Occurrence_Part_Of__USD_ ,
                    SUM(Occurrence_Attachment__USD_) AS Occurrence_Attachment__USD_
            INTO    EDW_PREPROD.dbo.tmp_LOOKUP_CRM_POL05_POL_LIMITS_FINAL
            FROM    EDW_PREPROD.dbo.tmp_LOOKUP_CRM_POL05_POL_LIMITS
            GROUP BY Policy_Number;

            CREATE STATISTICS missing_stat ON [EDW_PREPROD].[dbo].[tmp_LOOKUP_CRM_POL05_POL_LIMITS_FINAL] ( Policy_Number);


            SET @vsPrintMessage = 'CRM...POL table final...';
            IF EXISTS ( SELECT  *
                        FROM    EDW_PREPROD.dbo.sysobjects
                        WHERE   name = 'LOOKUP_CRM_POL_COUNTS_AMOUNTS' )
                DROP TABLE EDW_PREPROD.dbo.LOOKUP_CRM_POL_COUNTS_AMOUNTS;


            SELECT  LTRIM(RTRIM(base.Policy_Number)) AS Policy_Number ,
                    LTRIM(RTRIM(base.Policy_Name)) AS Policy_Name ,
                    base.Inception_Date ,
                    base.Expiry_Date ,
                    LTRIM(RTRIM(base.Policy_Status)) AS Policy_Status ,
                    CONVERT(VARCHAR(100), LTRIM(RTRIM(base.Assured_Name))) AS Assured_Name ,
                    LTRIM(RTRIM(base.Assured_Code)) AS Assured_Code ,
                    LTRIM(RTRIM(base.Broker_Name)) AS Broker_Name ,
                    LTRIM(RTRIM(base.Broker_Code)) AS Broker_Code ,
                    CONVERT(VARCHAR(255), '') AS Original_Broker_Name ,
                    CONVERT(VARCHAR(255), '') AS Original_Broker_Code ,
                    LTRIM(RTRIM(base.Branch_Group)) AS Branch_Group ,
                    LTRIM(RTRIM(base.Branch)) AS Branch ,
                    LTRIM(RTRIM(base.Product_Department_Name)) AS Product_Department_Name ,
                    LTRIM(RTRIM(base.LOB)) AS LOB ,
                    LTRIM(RTRIM(base.Insurer_Name)) AS Insurer_Name ,
                    LTRIM(RTRIM(base.UW_Name)) AS UW_Name ,
                    base.Policy_Record_Type ,
                    base.prod_name ,
                    base.prod_cd ,
                    ISNULL([03].Written_Premium__USD_, 0) AS [Estimated Premium (USD)] ,
                    ISNULL([04].Premium__USD_, 0) AS [Premium (USD)] ,
                    ISNULL([01].Claims_Count, 0) AS [Claims Count] ,
                    ISNULL([02].Gross_Loss___ALAE_Paid__USD_, 0) AS [Gross Loss & ALAE Paid (USD)] ,
                    ISNULL([05].Occurrence_Limit__USD_, 0) AS [Occurrence Limit (USD)] ,
                    ISNULL([05].Occurrence_Part_Of__USD_, 0) AS [Occurrence Part of (USD)] ,
                    ISNULL([05].Occurrence_Attachment__USD_, 0) AS [Occurrence Attachment (USD)] ,
                    STATUS_MAP.Stage ,
                    UW_OWNER_MAP.MatchFound ,
                    UW_OWNER_MAP.OwnerID ,
                    base.US_Business_Type
            INTO    EDW_PREPROD.dbo.LOOKUP_CRM_POL_COUNTS_AMOUNTS
            FROM    EDW_PREPROD.dbo.tmp_LOOKUP_CRM_POL00_BASE base
                    LEFT OUTER JOIN EDW_PREPROD.dbo.LOOKUP_CRM_STATUS_MAP STATUS_MAP ON base.Policy_Status = STATUS_MAP.[Policy Status]
                    LEFT OUTER JOIN EDW_PREPROD.dbo.LOOKUP_CRM_UW_OWNER_MAP UW_OWNER_MAP ON base.UW_Name = UW_OWNER_MAP.[Underwriter Name]
                    LEFT OUTER JOIN EDW_PREPROD.dbo.tmp_LOOKUP_CRM_POL03_EST_PREM [03] ON base.Policy_Number = [03].Policy_Number
                    LEFT OUTER JOIN EDW_PREPROD.dbo.tmp_LOOKUP_CRM_POL02_CLMS_AMT [02] ON base.Policy_Number = [02].Policy_Number
                    LEFT OUTER JOIN EDW_PREPROD.dbo.tmp_LOOKUP_CRM_POL05_POL_LIMITS_FINAL [05] ON base.Policy_Number = [05].Policy_Number
                    LEFT OUTER JOIN EDW_PREPROD.dbo.tmp_LOOKUP_CRM_POL04_PREM_USD [04] ON base.Policy_Number = [04].Policy_Number
                    LEFT OUTER JOIN EDW_PREPROD.dbo.tmp_LOOKUP_CRM_POL01_CLMS_COUNT [01] ON base.Policy_Number = [01].Policy_Number
            WHERE   ( base.Product_Department_Name NOT IN ( 'iBind',
                                                            'Program Business',
                                                            'SME' ) );


            IF NOT EXISTS ( SELECT  *
                            FROM    EDW_PREPROD.dbo.sysindexes
                            WHERE   name = 'ix_sf_crm_policies_policy_number'
                                    AND id = OBJECT_ID('EDW_PREPROD.[dbo].[LOOKUP_CRM_POL_COUNTS_AMOUNTS]') )
                BEGIN
                    CREATE NONCLUSTERED INDEX ix_sf_crm_policies_policy_number ON EDW_PREPROD.dbo.LOOKUP_CRM_POL_COUNTS_AMOUNTS (Policy_Number);
                END;




            UPDATE  EDW_PREPROD.dbo.LOOKUP_CRM_POL_COUNTS_AMOUNTS
            SET     Stage = 'Prospecting'
            WHERE   Stage IS NULL;


            UPDATE  EDW_PREPROD.dbo.LOOKUP_CRM_POL_COUNTS_AMOUNTS
            SET     OwnerID = '00570000000oNazAAE'
            WHERE   OwnerID IS NULL;


-- *************************************** delete closed won quotes
--delete 
--from EDW_PREPROD.dbo.LOOKUP_CRM_POL_COUNTS_AMOUNTS
--where policy_record_type='Quote'
--and stage = 'Closed Won'

            SET @vsPrintMessage = 'CRM...POL table DELETES...';
            UPDATE  EDW_PREPROD.dbo.LOOKUP_CRM_POL_COUNTS_AMOUNTS
            SET     Original_Broker_Name = CompanyName ,
                    Original_Broker_Code = CompanyCode
            FROM    EDW_PREPROD.dbo.LOOKUP_NAME_INVOLVEMENTS LKP
                    INNER JOIN EDW_PREPROD.dbo.LOOKUP_CRM_POL_COUNTS_AMOUNTS COUNTS_AMTS ON LKP.PolicyNumber = COUNTS_AMTS.Policy_Number
            WHERE   ( LKP.NameInvolvementCode = 'ORB' )
                    OR ( LKP.NameInvolvementCode = 'SBP' );

-- get those policies where Original Broker = Broker of Record and remove the ORB code
            IF EXISTS ( SELECT  *
                        FROM    EDW_PREPROD.dbo.sysobjects
                        WHERE   name = 'tmp_LOOKUP_CRM_ORB_BOR' )
                DROP TABLE EDW_PREPROD.dbo.tmp_LOOKUP_CRM_ORB_BOR;


            SELECT  LOOKUP_CRM_POL_COUNTS_AMOUNTS.Policy_Number ,
                    LOOKUP_CRM_POL_COUNTS_AMOUNTS.Broker_Code ,
                    LOOKUP_CRM_POL_COUNTS_AMOUNTS.Broker_Name ,
                    LOOKUP_NAME_INVOLVEMENTS.CompanyCode ,
                    LOOKUP_NAME_INVOLVEMENTS.CompanyName ,
                    UW_Name
            INTO    EDW_PREPROD.dbo.tmp_LOOKUP_CRM_ORB_BOR
            FROM    EDW_PREPROD.dbo.LOOKUP_CRM_POL_COUNTS_AMOUNTS LOOKUP_CRM_POL_COUNTS_AMOUNTS
                    INNER JOIN EDW_PREPROD.dbo.LOOKUP_NAME_INVOLVEMENTS LOOKUP_NAME_INVOLVEMENTS ON LOOKUP_CRM_POL_COUNTS_AMOUNTS.Policy_Number = LOOKUP_NAME_INVOLVEMENTS.PolicyNumber
                                                              AND LOOKUP_CRM_POL_COUNTS_AMOUNTS.Broker_Code = LOOKUP_NAME_INVOLVEMENTS.CompanyCode
            WHERE   ( LOOKUP_NAME_INVOLVEMENTS.NameInvolvementCode = 'ORB' )
            ORDER BY 1;

            UPDATE  EDW_PREPROD.dbo.LOOKUP_CRM_POL_COUNTS_AMOUNTS
            SET     Original_Broker_Name = '' ,
                    Original_Broker_Code = ''
            WHERE   Policy_Number IN (
                    SELECT  Policy_Number
                    FROM    EDW_PREPROD.dbo.tmp_LOOKUP_CRM_ORB_BOR );




-- select * from EDW_PREPROD.dbo.LOOKUP_CRM_POL_COUNTS_AMOUNTS



-- delete where policies not in CDC
            IF EXISTS ( SELECT  *
                        FROM    EDW_PREPROD.dbo.sysobjects
                        WHERE   name = 'LOOKUP_CRM_POL_COUNTS_AMOUNTS_tmp' )
                DROP TABLE EDW_PREPROD.dbo.LOOKUP_CRM_POL_COUNTS_AMOUNTS_tmp;


            IF EXISTS ( SELECT  *
                        FROM    EDW_PREPROD.dbo.sysobjects
                        WHERE   name = 'LOOKUP_CRM_POL_COUNTS_AMOUNTS_base' )
                DROP TABLE EDW_PREPROD.dbo.LOOKUP_CRM_POL_COUNTS_AMOUNTS_base;


            IF EXISTS ( SELECT  *
                        FROM    EDW_Staging.dbo.sysobjects
                        WHERE   name = 'MAP_CRM_CDC_tmp55' )
                DROP TABLE EDW_Staging.dbo.MAP_CRM_CDC_tmp55;

            IF EXISTS ( SELECT  *
                        FROM    EDW_Staging.dbo.sysobjects
                        WHERE   name = 'MAP_CRM_CDC_tmp6' )
                DROP TABLE EDW_Staging.dbo.MAP_CRM_CDC_tmp6;

            IF EXISTS ( SELECT  *
                        FROM    EDW_Staging.dbo.sysobjects
                        WHERE   name = 'MAP_CRM_CDC_tmp7' )
                DROP TABLE EDW_Staging.dbo.MAP_CRM_CDC_tmp7;



            SELECT  Policy_Number
            INTO    EDW_Staging.dbo.MAP_CRM_CDC_tmp55
            FROM    EDW_PREPROD.dbo.LOOKUP_CRM_POL_COUNTS_AMOUNTS
            WHERE   Policy_Number COLLATE SQL_Latin1_General_CP1_CI_AS IN (
                    SELECT DISTINCT
                            policynumber
                    FROM    EDW_Staging.dbo.MAP_CRM_POLCLM_CDC );

            SELECT  Policy_Number
            INTO    EDW_Staging.dbo.MAP_CRM_CDC_tmp6
            FROM    EDW_PREPROD.dbo.LOOKUP_CRM_POL_COUNTS_AMOUNTS
            WHERE   LEFT(Policy_Number, 7) COLLATE SQL_Latin1_General_CP1_CI_AS IN (
                    SELECT  leftpolnumber
                    FROM    EDW_Staging.dbo.MAP_CRM_POLCLM_CDC );

            SELECT  Policy_Number
            INTO    EDW_Staging.dbo.MAP_CRM_CDC_tmp7
            FROM    EDW_PREPROD.dbo.LOOKUP_CRM_POL_COUNTS_AMOUNTS amt
                    LEFT OUTER JOIN SRC_SF.dbo.Opportunity sf ON Policy_Number COLLATE DATABASE_DEFAULT = Genius_ID__c
            WHERE   sf.Genius_ID__c IS NULL;

            SELECT  *
            INTO    EDW_PREPROD.dbo.LOOKUP_CRM_POL_COUNTS_AMOUNTS_tmp
            FROM    EDW_PREPROD.dbo.LOOKUP_CRM_POL_COUNTS_AMOUNTS
            WHERE   Policy_Number IN (
                    SELECT DISTINCT
                            policy_number
                    FROM    ( SELECT    policy_number
                              FROM      EDW_Staging.dbo.MAP_CRM_CDC_tmp55
                              UNION ALL
                              SELECT    policy_number
                              FROM      EDW_Staging.dbo.MAP_CRM_CDC_tmp6
                              UNION ALL
                              SELECT    policy_number
                              FROM      EDW_Staging.dbo.MAP_CRM_CDC_tmp7
                            ) t1 );

---use EDW_PREPROD


            EXEC EDW_PREPROD.dbo.sp_rename 'LOOKUP_CRM_POL_COUNTS_AMOUNTS',
                'LOOKUP_CRM_POL_COUNTS_AMOUNTS_base';

--drop table EDW_PREPROD.dbo.LOOKUP_CRM_POL_COUNTS_AMOUNTS
            EXEC EDW_PREPROD.dbo.sp_rename 'LOOKUP_CRM_POL_COUNTS_AMOUNTS_tmp',
                'LOOKUP_CRM_POL_COUNTS_AMOUNTS';


-- delete Al Fantuzzi policies
            DELETE  FROM EDW_PREPROD.dbo.LOOKUP_CRM_POL_COUNTS_AMOUNTS
            WHERE   ( UW_Name = 'Al Fantuzzi'
                      AND Product_Department_Name <> 'Professional Lines'
                    );


-- dedup assureds
            UPDATE  EDW_PREPROD.dbo.LOOKUP_CRM_POL_COUNTS_AMOUNTS
            SET     Assured_Code = dupe.MapsTo
            FROM    EDW_PREPROD.dbo.LOOKUP_CRM_POL_COUNTS_AMOUNTS brk
                    INNER JOIN EDW_Staging.dbo.MAP_CRM_ASSURED_DUPES dupe ON dupe.Assured_Code = brk.Assured_Code COLLATE DATABASE_DEFAULT;


-- dedupe brokers
            UPDATE  EDW_PREPROD.dbo.LOOKUP_CRM_POL_COUNTS_AMOUNTS
            SET     Broker_Code = dupe.MapsTo
            FROM    EDW_PREPROD.dbo.LOOKUP_CRM_POL_COUNTS_AMOUNTS brk
                    INNER JOIN EDW_PREPROD.dbo.LOOKUP_CRM_BROKER_MAPS_FINAL dupe ON dupe.BrokerCode = brk.Broker_Code COLLATE DATABASE_DEFAULT;


-- dedupe orig brokers
            UPDATE  EDW_PREPROD.dbo.LOOKUP_CRM_POL_COUNTS_AMOUNTS
            SET     Original_Broker_Code = dupe.MapsTo
            FROM    EDW_PREPROD.dbo.LOOKUP_CRM_POL_COUNTS_AMOUNTS brk
                    INNER JOIN EDW_PREPROD.dbo.LOOKUP_CRM_BROKER_MAPS_FINAL dupe ON dupe.BrokerCode = brk.Original_Broker_Code COLLATE DATABASE_DEFAULT;


-- darwin direct
            UPDATE  EDW_PREPROD.dbo.LOOKUP_CRM_POL_COUNTS_AMOUNTS
            SET     OwnerID = '00570000001eWvOAAU' -- s ritchie
            WHERE   Broker_Name LIKE '%darwin direct%';



            DELETE  FROM EDW_PREPROD.dbo.LOOKUP_CRM_POL_COUNTS_AMOUNTS
            WHERE   Product_Department_Name = 'iBind'; 

            DELETE  FROM EDW_PREPROD.dbo.LOOKUP_CRM_POL_COUNTS_AMOUNTS
            WHERE   Policy_Number LIKE 'CLM%';

            DELETE  FROM EDW_PREPROD.dbo.LOOKUP_CRM_POL_COUNTS_AMOUNTS
            WHERE   Branch IN ( --'AWAC London Lloyds', 'AWAC Singapore Lloyds',
                    'AWAC Labuan' );

            DELETE  FROM EDW_PREPROD.dbo.LOOKUP_CRM_POL_COUNTS_AMOUNTS
            WHERE   Branch_Group = 'asia';

            DELETE  FROM EDW_PREPROD.dbo.LOOKUP_CRM_POL_COUNTS_AMOUNTS
            WHERE   Product_Department_Name = 'SME';

            DELETE  FROM EDW_PREPROD.dbo.LOOKUP_CRM_POL_COUNTS_AMOUNTS
            WHERE   Expiry_Date <= '12/31/2010';

-- specific cleanups

            DELETE  FROM EDW_PREPROD.dbo.LOOKUP_CRM_POL_COUNTS_AMOUNTS
            WHERE   Policy_Number = 'SC019507/002A'
                    AND Expiry_Date = '2016-03-07 00:00:00.000';


            DELETE  FROM SRC_SF.dbo.Opportunity_Load
            WHERE   Policy_Number__c = 'SP019282/002A'
                    AND Inception_Date__c = '2015-03-04 00:00:00.000';

            DELETE  FROM EDW_PREPROD.dbo.LOOKUP_CRM_POL_COUNTS_AMOUNTS
            WHERE   Policy_Number = 'SC007271/010A'
                    AND Policy_Status = 'Uncoded';

			DELETE  FROM EDW_PREPROD.dbo.LOOKUP_CRM_POL_COUNTS_AMOUNTS
			WHERE   Policy_Number = 'SC013627/008A'
			AND Policy_Status = 'Uncoded';
			-- end specific cleanups

--select amt.* 
--into edw_preprod.dbo.LOOKUP_CRM_POL_COUNTS_AMOUNTS_miss
--from edw_preprod.dbo.LOOKUP_CRM_POL_COUNTS_AMOUNTS amt -- 95220
--left outer join src_sf.dbo.Opportunity sf
--on amt.policy_number = sf.genius_id__c collate database_default
--where id is null

            SELECT DISTINCT Broker_Code
            into    #tmp_crm_broker_cleansed
            FROM    EDW_PREPROD.dbo.LOOKUP_CRM_POL_COUNTS_AMOUNTS

            insert into #tmp_crm_broker_cleansed
            SELECT DISTINCT Original_Broker_Code
            FROM    EDW_PREPROD.dbo.LOOKUP_CRM_POL_COUNTS_AMOUNTS

            insert into #tmp_crm_broker_cleansed
            SELECT DISTINCT NANACD
            FROM    SRC_GENIUS_DB.dbo.GENZNNACHG
            WHERE   DATEDIFF(DAY, COLLECTIONDATE, GETDATE()) <= 5 

            CREATE NONCLUSTERED INDEX idx_tmp_brokers ON #tmp_crm_broker_cleansed (Broker_Code)

            DELETE  FROM EDW_PREPROD.dbo.LOOKUP_CRM_Broker_CLEANSED
            WHERE   Broker_Code NOT IN (select Broker_Code collate database_default from #tmp_crm_broker_cleansed)

            drop table #tmp_crm_broker_cleansed

            SELECT DISTINCT Assured_Code
            into    #tmp_crm_assured_cleansed
            FROM    EDW_PREPROD.dbo.LOOKUP_CRM_POL_COUNTS_AMOUNTS

            insert into #tmp_crm_assured_cleansed
            SELECT DISTINCT NANACD
            FROM    SRC_GENIUS_DB.dbo.GENZNNACHG
            WHERE   DATEDIFF(DAY, COLLECTIONDATE, GETDATE()) <= 5

            CREATE NONCLUSTERED INDEX idx_tmp_assrds ON #tmp_crm_assured_cleansed (Assured_Code)

            DELETE  FROM EDW_PREPROD.dbo.LOOKUP_CRM_Assured_CLEANSED
            WHERE   Assured_Code NOT IN (select Assured_Code collate database_default from #tmp_crm_assured_cleansed)

            drop table #tmp_crm_assured_cleansed

-- drop tmp tables
            SET @vsPrintMessage = 'drop temp tables...';

            IF EXISTS ( SELECT  *
                        FROM    EDW_Staging.dbo.sysobjects
                        WHERE   name = 'MAP_CRM_POLICY_CDC' )
                DROP TABLE EDW_Staging.dbo.MAP_CRM_POLICY_CDC;


            IF EXISTS ( SELECT  *
                        FROM    EDW_Staging.dbo.sysobjects
                        WHERE   name = 'MAP_CRM_CDC_tmp1' )
                DROP TABLE EDW_Staging.dbo.MAP_CRM_CDC_tmp1;

            IF EXISTS ( SELECT  *
                        FROM    EDW_Staging.dbo.sysobjects
                        WHERE   name = 'MAP_CRM_CDC_tmp2' )
                DROP TABLE EDW_Staging.dbo.MAP_CRM_CDC_tmp2;

            IF EXISTS ( SELECT  *
                        FROM    EDW_Staging.dbo.sysobjects
                        WHERE   name = 'MAP_CRM_CDC_tmp3' )
                DROP TABLE EDW_Staging.dbo.MAP_CRM_CDC_tmp3;

            IF EXISTS ( SELECT  *
                        FROM    EDW_Staging.dbo.sysobjects
                        WHERE   name = 'MAP_CRM_CDC_tmp4' )
                DROP TABLE EDW_Staging.dbo.MAP_CRM_CDC_tmp4;

            IF EXISTS ( SELECT  *
                        FROM    EDW_Staging.dbo.sysobjects
                        WHERE   name = 'MAP_CRM_CLM_CDC' )
                DROP TABLE EDW_Staging.dbo.MAP_CRM_CLM_CDC;

            IF EXISTS ( SELECT  *
                        FROM    EDW_Staging.dbo.sysobjects
                        WHERE   name = 'MAP_CRM_POLCLM_CDC' )
                DROP TABLE EDW_Staging.dbo.MAP_CRM_POLCLM_CDC;


            IF EXISTS ( SELECT  *
                        FROM    EDW_PREPROD.dbo.sysobjects
                        WHERE   name = 'tmp_LOOKUP_CRM_POL00_BASE' )
                DROP TABLE EDW_PREPROD.dbo.tmp_LOOKUP_CRM_POL00_BASE;


            IF EXISTS ( SELECT  *
                        FROM    EDW_PREPROD.dbo.sysobjects
                        WHERE   name = 'tmp_LOOKUP_CRM_POL01_CLMS_COUNT' )
                DROP TABLE EDW_PREPROD.dbo.tmp_LOOKUP_CRM_POL01_CLMS_COUNT;


            IF EXISTS ( SELECT  *
                        FROM    EDW_PREPROD.dbo.sysobjects
                        WHERE   name = 'tmp_LOOKUP_CRM_POL02_CLMS_AMT' )
                DROP TABLE EDW_PREPROD.dbo.tmp_LOOKUP_CRM_POL02_CLMS_AMT;


            IF EXISTS ( SELECT  *
                        FROM    EDW_PREPROD.dbo.sysobjects
                        WHERE   name = 'tmp_LOOKUP_CRM_POL03_EST_PREM' )
                DROP TABLE EDW_PREPROD.dbo.tmp_LOOKUP_CRM_POL03_EST_PREM;


            IF EXISTS ( SELECT  *
                        FROM    EDW_PREPROD.dbo.sysobjects
                        WHERE   name = 'tmp_LOOKUP_CRM_POL04_PREM_USD' )
                DROP TABLE EDW_PREPROD.dbo.tmp_LOOKUP_CRM_POL04_PREM_USD;


            IF EXISTS ( SELECT  *
                        FROM    EDW_PREPROD.dbo.sysobjects
                        WHERE   name = 'tmp_LOOKUP_CRM_POL05_POL_LIMITS' )
                DROP TABLE EDW_PREPROD.dbo.tmp_LOOKUP_CRM_POL05_POL_LIMITS;


            IF EXISTS ( SELECT  *
                        FROM    EDW_PREPROD.dbo.sysobjects
                        WHERE   name = 'tmp_LOOKUP_CRM_ORB_BOR' )
                DROP TABLE EDW_PREPROD.dbo.tmp_LOOKUP_CRM_ORB_BOR;


            IF EXISTS ( SELECT  *
                        FROM    EDW_PREPROD.dbo.sysobjects
                        WHERE   name = 'LOOKUP_CRM_POL_COUNTS_AMOUNTS_tmp' )
                DROP TABLE EDW_PREPROD.dbo.LOOKUP_CRM_POL_COUNTS_AMOUNTS_tmp;


            IF EXISTS ( SELECT  *
                        FROM    EDW_PREPROD.dbo.sysobjects
                        WHERE   name = 'LOOKUP_CRM_POL_COUNTS_AMOUNTS_base' )
                DROP TABLE EDW_PREPROD.dbo.LOOKUP_CRM_POL_COUNTS_AMOUNTS_base;


--if exists (select * from edw_staging.dbo.sysobjects where name = 'MAP_CRM_CDC_tmp5')
--drop table edw_staging.dbo.MAP_CRM_CDC_tmp5

            IF EXISTS ( SELECT  *
                        FROM    EDW_Staging.dbo.sysobjects
                        WHERE   name = 'MAP_CRM_CDC_tmp6' )
                DROP TABLE EDW_Staging.dbo.MAP_CRM_CDC_tmp6;

            IF EXISTS ( SELECT  *
                        FROM    EDW_Staging.dbo.sysobjects
                        WHERE   name = 'MAP_CRM_CDC_tmp7' )
                DROP TABLE EDW_Staging.dbo.MAP_CRM_CDC_tmp7;


            SET @vsPrintMessage = 'drop temp tables...DONE';


            EXEC ETL.audit.log_isql_etl_end @ps_table_name = 'SSIS.usp_CRM_Policies'; 

        END TRY



        BEGIN CATCH
            EXEC ETL.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage;
        END CATCH;

        SET NOCOUNT OFF;

    END;

