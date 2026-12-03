-- Database: EDW_PREPROD
-- Schema: Reporting
-- Procedure: usp_Dim_Policy


CREATE   PROCEDURE [Reporting].[usp_Dim_Policy](
    @refreshType                 AS VARCHAR(20) = 'Incremental', -- {'Incremental', 'Full refresh'}
    @incrementalRelativePeriods AS int = 0,
    @fullRefreshMinYear         AS int = 1900
)
AS

    -- =============================================
    -- Description: 
    --          Dim_Policy
    -- 
    -- =============================================

    SET NOCOUNT ON;
    DECLARE 
        @cutOffDate AS DATE = '2999-01-01',
        @maxCREATED_DATE AS DATETIME; -- = (SELECT Max(CREATED_DATE) FROM Reporting.Dim_Policy);


    ---------------------------------------------------------------
    -- STEP 1) Check and set run variables
    ---------------------------------------------------------------
    IF (UPPER(@refreshType) = 'INCREMENTAL' AND @incrementalRelativePeriods BETWEEN -60 AND 0)
        BEGIN 
            SET @refreshType = 'Incremental';
            IF @incrementalRelativePeriods = 0 SET @incrementalRelativePeriods = -1;     -- default current plus previous closed (GWP, Claims may trim down to 0 but not worth it here)
            SET @cutOffDate = (
                SELECT CAST(REPLACE(MIN(cutOffPeriod), '/', '-') + '-01' AS DATE)
                FROM (SELECT CloseDate, LAG(ReportingMonth, ABS(@incrementalRelativePeriods)) OVER (ORDER BY ReportingMonth) AS cutOffPeriod FROM EDW_PREPROD.dbo.LOOKUP_MONTH_END WITH (NOLOCK)) x
                WHERE GETDATE() <= DATEADD(DAY, 2, CloseDate) -- (+2 day buffer to clear monthend)
            );
            PRINT 'Incremental load, @cutOffDate: ' + FORMAT(@cutOffDate, 'dd/MM/yyyy');
        END
            
    ELSE IF UPPER(@refreshType) = 'FULL REFRESH'
        BEGIN
            SET @refreshType = 'Full refresh';
            SET @cutOffDate = DATEFROMPARTS( @fullRefreshMinYear, 1, 1 );
            PRINT 'Full refresh. Truncate, @cutOffDate: ' + FORMAT(@cutOffDate, 'dd/MM/yyyy');
        END
    
    ELSE
        BEGIN
            PRINT 'BAD PARAMETERS - @refreshType: ' + @refreshType + ' {Incremental/Full refresh}; @incrementalRelativePeriods: ' + cast(@incrementalRelativePeriods AS varchar(20));
            RETURN
        END;
    ---------------------------------------------------------------
        
        
    -----------------------------------------------------------
    -- STEP 2a) Build full TMP_Policy_Attributes_ALL temp table
    -----------------------------------------------------------

    WITH Q_Binder_Master_Policies AS (
                SELECT
                    BINDER.policynumber AS policynumber,
                    MIN(BINDER.PolicyType) AS PolicyType, 
                    --MIN(BINDER.masterpolicy) AS masterpolicy,
                    MIN(BINDER.calculatedmasterpolicy) AS calculatedmasterpolicy
                FROM (
                    SELECT
                        COALESCE(PLCY_NBR, 'Uncoded') AS calculatedmasterpolicy, 
                        PolicyNumber AS policynumber,
                        PolicyType, 
                        masterpolicy AS masterpolicy
                    FROM (
                        SELECT
                            LOOKUP_BINDER.policynumber, 
                            LOOKUP_BINDER.PolicyType,
                            LOOKUP_BINDER.masterpolicy,
                            MIN(PLCY_SECT_DET) OVER( PARTITION BY PLCY_NBR ) AS min_PLCY_SECT_DET,
                            PLCY_NBR, 
                            BE_ID
                        FROM (
                                
                                    SELECT
                                        MAX( CASE WHEN MasterPolicy = '' THEN PolicyNumber ELSE MasterPolicy END) AS calculatedmasterpolicy,                             
                                        policynumber,
                                        PolicyType, 
                                        MAX(masterpolicy) AS masterpolicy 
                                    FROM
                                        EDW_PREPROD.dbo.LOOKUP_BINDER_GENIUS BinderGenius WITH (NOLOCK)
                                    GROUP BY 
                                        policynumber,
                                        PolicyType
                                    
                                UNION ALL
                                    
                                    SELECT
                                        CASE WHEN MasterPolicy = '' THEN PolicyNumber ELSE MasterPolicy END AS CalculatedMasterPolicy, 
                                        PolicyNumber,
                                        PolicyType, 
                                        MasterPolicy 
                                    FROM
                                        EDW_PREPROD.dbo.LOOKUP_BINDER_OB MainOB WITH (NOLOCK)
                                    
                                UNION ALL
                                    
                                    SELECT
                                        CASE WHEN LTRIM(MasterPolicy) = 'N/A' THEN PolicyNumber ELSE MasterPolicy END AS CalculatedMasterPolicy, 
                                        PolicyNumber,
                                        PolicyType, 
                                        CASE WHEN LTRIM(MasterPolicy) = 'N/A' THEN '' ELSE MasterPolicy END AS MasterPolicy
                                    FROM
                                        EDW_PREPROD.dbo.LOOKUP_BINDER_WEBSURE WebsureBinder WITH (NOLOCK)

                            ) LOOKUP_BINDER (calculatedmasterpolicy, PolicyNumber, policytype, masterpolicy) --, yoa, bordereaufrequency, masterepi, Source, EPI_CCY)
                                
                                INNER JOIN 
                            EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd WITH (NOLOCK)
                                ON CalculatedMasterPolicy = mpd.PLCY_NBR 
                                AND mpd.BE_ID = mpd.PLCY_SECT_DET
                        ) BINDER_MPD_Source_CTE 
                    WHERE 
                        COALESCE(min_PLCY_SECT_DET, '-9999') = COALESCE(BE_ID, '-9999')
                ) BINDER 
                GROUP BY 
                    BINDER.policynumber
    )

    SELECT
        HASHBYTES('SHA2_256', CONCAT(
            BE_ID,
            Policy_Number,
            Policy_Section_Detail_Code,
            Master_Policy_Calculated,
            Master_Policy_Agreement_Type,                  
            Policy_Source,
            Branch,
            Branch_Group,
            Product_Code,
            Product,
            Renewal_Business_Description,
            Policy_is_Renewable,
            Assumed_Direct_Flag,
            PL_Primary_Excess_Flag,
            Lead_Follow,
            ADR_Level,
            Product_Department_Name,
            LOB_Code,
            LOB,
            Policy_Renewal_of,
            Policy_Status,
            Underwriting_Year,
            Inception_Date,
            Expiry_Date,
            Assured_Code,
            Assured_Legal_Name,
            Assured_Country,
            Reassured_Legal_Name,
            Section_Detail_Name,
            
            MAX(AWAC___Total),
            MAX(Occurrence_Limit__USD_),
            MAX(Occurrence_Attachment__USD_),
            MAX(Occurrence_Part_Of__USD_),
            MAX(Total_AWAC_Gross_Limit),
            MAX(Gross_Limit_TSI__USD_),
            MAX(Total_Insured_Value__Original_),
            MAX(Total_Insured_Value__USD_),
            MAX(Aggregate_Liability_Limit__USD_),
            MAX(Aggregate_Liability_Attachment__USD_),
            MAX(Aggregate_Liability_Part_Of__USD_),
            MAX(AW_TSI_PML__USD_),
            MAX(PML_100___USD_),
            
            Risk_Location_Country,
            Reassured_Country,
            MAX(Underwriter_Name),
            Assured_NAIC_Sector,
            Assured_NAIC_Subsector,
            Assured_NAIC_Industry,
            Assured_NAIC_Industry_Group,
            MAX(PUC_Code),
            MAX(PUC),
            Broker_Code,
            Broker_Legal_Name,
            Broker_Group,
            Distribution_Channel__AAO_
        ))
        AS pa_hash,

        BE_ID,
        Policy_Number,
        Policy_Section_Detail_Code,
        Master_Policy_Calculated,
        Master_Policy_Agreement_Type,                  
        Policy_Source,
        Branch,
        Branch_Group,
        Product_Code,
        Product,
        Renewal_Business_Description,
        Policy_is_Renewable,
        Assumed_Direct_Flag,
        PL_Primary_Excess_Flag,
        Lead_Follow,
        ADR_Level,
        Product_Department_Name,
        LOB_Code,
        LOB,
        Policy_Renewal_of,
        Policy_Status,
        Underwriting_Year,
        Inception_Date,
        Expiry_Date,
        Assured_Code,
        Assured_Legal_Name,
        Assured_Country,
        Reassured_Legal_Name,
        Section_Detail_Name,
        
        MAX(AWAC___Total)                           AS AWAC___Total,
        MAX(Occurrence_Limit__USD_)                 AS Occurrence_Limit__USD_,
        MAX(Occurrence_Attachment__USD_)            AS Occurrence_Attachment__USD_,
        MAX(Occurrence_Part_Of__USD_)               AS Occurrence_Part_Of__USD_,
        MAX(Total_AWAC_Gross_Limit)                 AS Total_AWAC_Gross_Limit,
        MAX(Gross_Limit_TSI__USD_)                  AS Gross_Limit_TSI__USD_,
        MAX(Total_Insured_Value__Original_)         AS Total_Insured_Value__Original_,
        MAX(Total_Insured_Value__USD_)               AS Total_Insured_Value__USD_,
        MAX(Aggregate_Liability_Limit__USD_)        AS Aggregate_Liability_Limit__USD_,
        MAX(Aggregate_Liability_Attachment__USD_)   AS Aggregate_Liability_Attachment__USD_,
        MAX(Aggregate_Liability_Part_Of__USD_)      AS Aggregate_Liability_Part_Of__USD_,
        MAX(AW_TSI_PML__USD_)                       AS AW_TSI_PML__USD_,
        MAX(PML_100___USD_)                         AS PML_100___USD_,
        
        Risk_Location_Country,
        Reassured_Country,
        MAX(Underwriter_Name)    AS Underwriter_Name,
        Assured_NAIC_Sector,
        Assured_NAIC_Subsector,
        Assured_NAIC_Industry,
        Assured_NAIC_Industry_Group,
        MAX(PUC_Code)   AS PUC_Code,
        MAX(PUC)        AS PUC,
        Broker_Code,
        Broker_Legal_Name,
        Broker_Group,
        Distribution_Channel__AAO_,
        GETDATE() AS CREATED_DATE
        
    INTO
        #TMP_Policy_Attributes_ALL
        
    FROM
        (
        SELECT
            POLICY_DIRECT0.BE_ID                         AS BE_ID, 
            POLICY_DIRECT0.PLCY_NBR                     AS Policy_Number, 
            ATT_PLCY_SECT_DET_DIRECT4.PLCY_SECT_DET_CD   AS Policy_Section_Detail_Code, 
            BINDER1.calculatedmasterpolicy              AS Master_Policy_Calculated,
            COALESCE(BINDER1.PolicyType, 'Open Market') AS Master_Policy_Agreement_Type,  
            POLICY_DIRECT0.policy_source                AS Policy_Source, 
            BRANCH_POLICY.TXN_BRCH_NAME                 AS Branch,
            POLICY_DIRECT0.BRCH_GRP_NAME                AS Branch_Group, 
            POLICY_DIRECT0.PROD_CD                      AS Product_Code, 
            POLICY_DIRECT0.PROD_NAME                    AS Product, 
            POLICY_DIRECT0.RENEW_BUS_NAME               AS Renewal_Business_Description, 
            LOOKUP_POLICY_ADDITIONAL_DETAILS.IsRenewable    AS Policy_is_Renewable, 
            POLICY_DIRECT0.ASSMD_DIRECT_NAME                AS Assumed_Direct_Flag, 
            CASE ATT_PLCY_SECT_DET_DIRECT4.PLCY_SD_CAPT
                WHEN 'No' THEN 'Excess'
                WHEN 'Yes' THEN 'Primary'
                ELSE ATT_PLCY_SECT_DET_DIRECT4.PLCY_SD_CAPT
            END 
              AS PL_Primary_Excess_Flag, 
            LOOKUP_POLICY_ADDITIONAL_DETAILS.LEAD_FOLLOW_FLAG          AS Lead_Follow, 
            ATT_PLCY_DIRECT.ADR_LEVEL                                  AS ADR_Level, 
            LOOKUP_PRODUCT_DEPT_LOB_PLCY.[Product Department Name]     AS Product_Department_Name, 
            LOOKUP_PRODUCT_DEPT_LOB_PLCY.[LOB Code]                    AS LOB_Code, 
            LOOKUP_PRODUCT_DEPT_LOB_PLCY.LOB                           AS LOB, 
            POLICY_DIRECT0.PLCY_RENEW_OF                               AS Policy_Renewal_of, 
            POLICY_DIRECT0.PLCY_STAT_NAME                              AS Policy_Status, 
            CASE WHEN ISNUMERIC(POLICY_DIRECT0.UW__1) = 1 THEN CAST(POLICY_DIRECT0.UW__1 AS INT) END   AS Underwriting_Year, 
            ATT_PLCY_DIRECT.INCEPT__1                                  AS Inception_Date, 
            ATT_PLCY_DIRECT.EXP__1                                     AS Expiry_Date, 
            LOOKUP_POLICY_ASSURED_ADDRESS_Policy.Assured_Code           AS Assured_Code,
            LOOKUP_POLICY_ASSURED_ADDRESS_Policy.Assured_Legal_Name    AS Assured_Legal_Name, 
            LOOKUP_POLICY_ASSURED_ADDRESS_Policy.Assured_Country       AS Assured_Country, 
            POLICY_DIRECT0.REASSRD_LEGAL_NM                             AS Reassured_Legal_Name, 
            ATT_PLCY_SECT_DET_DIRECT4.BE_NAME                          AS Section_Detail_Name, 

            CASE 
                WHEN 
                    COALESCE(
                        ATT_PLCY_SECT_DET_DIRECT4.AWAC_PCT_TOTAL, 
                        '0') > '0'
                    THEN
                        ATT_PLCY_SECT_DET_DIRECT4.AWAC_PCT_TOTAL
                ELSE 
                    
                    CASE 
                        WHEN ATT_PLCY_SECT_DET_DIRECT4.AWAC_PCT > 0 THEN ATT_PLCY_SECT_DET_DIRECT4.AWAC_PCT
                        WHEN ATT_PLCY_SECT_DET_DIRECT4.OCC_PART_OF > 0 THEN ROUND((CAST(ATT_PLCY_SECT_DET_DIRECT4.OCC_LIMIT AS DOUBLE PRECISION) / NULLIF(ATT_PLCY_SECT_DET_DIRECT4.OCC_PART_OF, 0)) * 100, 2)
                        WHEN ATT_PLCY_SECT_DET_DIRECT4.AGG_LIAB_PART_OF > 0 THEN ROUND((CAST(ATT_PLCY_SECT_DET_DIRECT4.AGG_LIAB_LIMIT AS DOUBLE PRECISION) / NULLIF(ATT_PLCY_SECT_DET_DIRECT4.AGG_LIAB_PART_OF, 0)) * 100, 2)
                        ELSE 100.00
                    END
            END 
              AS AWAC___Total, 
            ATT_PLCY_SECT_DET_DIRECT4.OCC_LIMIT * ATT_PLCY_SECT_DET_DIRECT4.OCC_EXCH_RT               AS Occurrence_Limit__USD_, 
            ATT_PLCY_SECT_DET_DIRECT4.OCC_ATTACH * ATT_PLCY_SECT_DET_DIRECT4.OCC_EXCH_RT              AS Occurrence_Attachment__USD_, 
            ATT_PLCY_SECT_DET_DIRECT4.OCC_PART_OF * ATT_PLCY_SECT_DET_DIRECT4.OCC_EXCH_RT             AS Occurrence_Part_Of__USD_, 
            ATT_PLCY_SECT_DET_DIRECT4.TOTAL_AWAC_G_LIM                                                AS Total_AWAC_Gross_Limit, 
            ATT_PLCY_SECT_DET_DIRECT4.GROSS_LIMIT_USD                                                 AS Gross_Limit_TSI__USD_,
            ATT_PLCY_SECT_DET_DIRECT4.TIV                                                             AS Total_Insured_Value__Original_,
            ATT_PLCY_SECT_DET_DIRECT4.TIV * TIV_EXCH_RT                                               AS Total_Insured_Value__USD_,
            ATT_PLCY_SECT_DET_DIRECT4.AGG_LIAB_LIMIT * ATT_PLCY_SECT_DET_DIRECT4.AGG_LIAB_EXCH_RT     AS Aggregate_Liability_Limit__USD_, 
            ATT_PLCY_SECT_DET_DIRECT4.AGG_LIAB_ATTACH * ATT_PLCY_SECT_DET_DIRECT4.AGG_LIAB_EXCH_RT    AS Aggregate_Liability_Attachment__USD_, 
            ATT_PLCY_SECT_DET_DIRECT4.AGG_LIAB_PART_OF * ATT_PLCY_SECT_DET_DIRECT4.AGG_LIAB_EXCH_RT   AS Aggregate_Liability_Part_Of__USD_, 
            COALESCE( LOOKUP_PML.AWTSIUSD, 0.00)                                                      AS AW_TSI_PML__USD_, 
            COALESCE( LOOKUP_PML.PMLAmountUSD, 0.00)                                                  AS PML_100___USD_, 
            
            POLICY_DIRECT0.RISK_LOC_CTRY_NAME                     AS Risk_Location_Country, 
            POLICY_DIRECT0.REASSRD_CTRY                           AS Reassured_Country, 
            POLICY_DIRECT0.UW_NAME                                AS Underwriter_Name, 
            NAIC_2007_Assured.Sector                              AS Assured_NAIC_Sector, 
            NAIC_2007_Assured.Subsector                           AS Assured_NAIC_Subsector, 
            NAIC_2007_Assured.Industry                            AS Assured_NAIC_Industry, 
            NAIC_2007_Assured.Industry_Group                      AS Assured_NAIC_Industry_Group, 
            POLICY_DIRECT0.PLCY_PUC_CD                            AS PUC_Code, 
            POLICY_DIRECT0.PLCY_PUC_NAME                          AS PUC,
            
            BROKER_policy_ATT_BRKR_EDW.BRKR_CD                        AS Broker_Code, 
            LTRIM(RTRIM(BROKER_policy_ATT_BRKR_EDW.BRKR_LEGAL_NM))    AS Broker_Legal_Name, 
            POLICY_DIRECT0.BRKRGRP_NAME                                AS Broker_Group, 
            CASE 
                WHEN BRANCH_POLICY.TXN_BRCH_NAME IN ('AWAC Hong Kong', 'AWAC Hong Kong Astra')
                    THEN CASE 
                        WHEN POLICY_DIRECT0.ASSMD_DIRECT_NAME = 'Assumed' THEN 'RI Inwards'
                        WHEN SUBSTRING(LTRIM(RTRIM(BROKER_policy_ATT_BRKR_EDW.BRKR_LEGAL_NM)), 1, 3) = 'IRD' THEN 'Network Servicing'
                        WHEN POLICY_DIRECT0.policy_source = 'GENIUS' 
                        AND LU_PolicyNotes_ServicingPolicy.PolicyNumber Is Not Null
                            THEN 'Network Servicing'
                        WHEN COALESCE(MAP_AAO_BROKER_TYPE.BrokerTypeCode, '') = '' 
                        AND POLICY_DIRECT0.policy_source = 'GENIUS'
                            THEN 'HK International Brokers'
                        ELSE 
                            GD8__Distribution.[Channel-HK]
                    END
                    
                WHEN BRANCH_POLICY.TXN_BRCH_NAME IN ('AWAC Singapore', 'AWAC Singapore Astra', 'AWAC Singapore Lloyds')
                    THEN CASE 
                        WHEN POLICY_DIRECT0.ASSMD_DIRECT_NAME = 'Assumed'     THEN 'RI Inwards'
                        WHEN SUBSTRING(POLICY_DIRECT0.PLCY_NBR, 1, 1) = 'V'   THEN 'Network Servicing'
                        WHEN POLICY_DIRECT0.policy_source = 'GENIUS' 
                        AND LU_PolicyNotes_ServicingPolicy.PolicyNumber Is Not Null
                            THEN 'Network Servicing'
                        WHEN COALESCE(MAP_AAO_BROKER_TYPE.BrokerTypeCode, '') = '' 
                        AND POLICY_DIRECT0.policy_source = 'GENIUS'
                            THEN 'SG Broker'
                        ELSE 
                            GD8__Distribution.[Channel-SG]
                    END
                ELSE ''
            END 
              AS Distribution_Channel__AAO_,
               
            GETDATE() AS CREATED_DATE
            
        FROM
            EDW_PREPROD.dbo.MAP_POLICY_DIRECT        POLICY_DIRECT0 WITH (NOLOCK)

                LEFT OUTER JOIN
            EDW_PREPROD.dbo.ATT_BRKR_EDW             BROKER_policy_ATT_BRKR_EDW WITH (NOLOCK)
                ON POLICY_DIRECT0.BRKR = BROKER_policy_ATT_BRKR_EDW.BE_ID
                AND NOT (BROKER_policy_ATT_BRKR_EDW.BE_ID LIKE 'RI_%')      

                LEFT OUTER JOIN
            EDW_PREPROD.dbo.MAP_AAO_BROKER_TYPE         MAP_AAO_BROKER_TYPE WITH (NOLOCK)
                ON BROKER_policy_ATT_BRKR_EDW.BRKR_CD = MAP_AAO_BROKER_TYPE.CompanyCode

                LEFT OUTER JOIN
            [DM_DataStandard].DBO.[DirectGD8Mapping]        GD8__Distribution WITH (NOLOCK)
                ON MAP_AAO_BROKER_TYPE.BrokerTypeCode = GD8__Distribution.Broker_Type_Code

                LEFT OUTER JOIN
            EDW_PREPROD.dbo.ATT_PLCY_EDW         ATT_PLCY_DIRECT WITH (NOLOCK)
                ON POLICY_DIRECT0.MSTR_PLCY_CD = ATT_PLCY_DIRECT.MSTR_PLCY_CD

                LEFT OUTER JOIN
            EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW          ATT_PLCY_SECT_DET_DIRECT4 WITH (NOLOCK)
                ON POLICY_DIRECT0.PLCY_SECT_DET = ATT_PLCY_SECT_DET_DIRECT4.BE_ID

                LEFT OUTER JOIN
            EDW_PREPROD.dbo.VW_BRANCH       BRANCH_POLICY WITH (NOLOCK)
                ON POLICY_DIRECT0.BRANCH_CD = BRANCH_POLICY.TXN_BRCH_CD

                LEFT OUTER JOIN
            EDW_PREPROD.dbo.LOOKUP_POLICY_NOTES       LU_PolicyNotes_ServicingPolicy WITH (NOLOCK)
                ON POLICY_DIRECT0.PLCY_NBR = LU_PolicyNotes_ServicingPolicy.PolicyNumber
                AND Code = '|ALL|'
                AND Code_Group = 'Group To Policy' 
                AND Note Like '%|GRS Type of Policy>|Servicing Policy|<GRS Type of Policy|%'

                LEFT OUTER JOIN
            EDW_PREPROD.dbo.LOOKUP_POLICY_ADDITIONAL_DETAILS       LOOKUP_POLICY_ADDITIONAL_DETAILS WITH (NOLOCK)
                ON LOOKUP_POLICY_ADDITIONAL_DETAILS.PolicyNumber = POLICY_DIRECT0.PLCY_NBR

                LEFT OUTER JOIN
            EDW_PREPROD.dbo.LOOKUP_POLICY_ASSURED_ADDRESS       LOOKUP_POLICY_ASSURED_ADDRESS_Policy WITH (NOLOCK)
                ON LOOKUP_POLICY_ASSURED_ADDRESS_Policy.Assured_Code = POLICY_DIRECT0.ASSRD_CD


                LEFT OUTER JOIN ( -- EDW_PREPROD.dbo.VW_PRODUCT_DEPT_LOB - dedupe logic not case sensitive, inconsistent results on subsequent runs
                            SELECT   
                                [Product Group Code] ,
                                [Product Department Code],
                                [LOB Code],
                                MIN([Product Group Name]      COLLATE Latin1_General_CS_AI) as [Product Group Name],
                                MIN([Product Department Name] COLLATE Latin1_General_CS_AI) as [Product Department Name],
                                MIN(LOB                        COLLATE Latin1_General_CS_AI) as LOB
                            FROM 
                                EDW_PREPROD.dbo.LOOKUP_PRODUCT_DEPT_LOB WITH (NOLOCK)
                            GROUP BY
                                [Product Group Code] ,
                                [Product Department Code],
                                [LOB Code]      
                ) 
                AS LOOKUP_PRODUCT_DEPT_LOB_PLCY    
                    ON POLICY_DIRECT0.PLCY_PROD_GRP_CD     = LOOKUP_PRODUCT_DEPT_LOB_PLCY.[Product Group Code] 
                    AND POLICY_DIRECT0.PLCY_PROD_DEPT_CD   = LOOKUP_PRODUCT_DEPT_LOB_PLCY.[Product Department Code]
                    AND POLICY_DIRECT0.PLCY_LOB_CD        = LOOKUP_PRODUCT_DEPT_LOB_PLCY.[LOB Code]

                LEFT OUTER JOIN
            EDW_PREPROD.dbo.NAIC_2007         NAIC_2007_Assured WITH (NOLOCK)
                ON POLICY_DIRECT0.ASSRD_NAIC = NAIC_2007_Assured.NAIC_Code

                LEFT OUTER JOIN
            Q_Binder_Master_Policies      BINDER1 WITH (NOLOCK)
                ON POLICY_DIRECT0.PLCY_NBR = BINDER1.policynumber   COLLATE Latin1_General_CI_AI

                LEFT OUTER JOIN
            EDW_PREPROD.dbo.LOOKUP_PML         LOOKUP_PML WITH (NOLOCK)
                ON POLICY_DIRECT0.PLCY_CD         = LOOKUP_PML.PolicyCode 
                AND POLICY_DIRECT0.MSTR_PLCY_CD_2 = LOOKUP_PML.SectionDetailCode 
                                                                
        WHERE
            -- Attributes for any rsdu,rsdc entries
            POLICY_DIRECT0.BE_ID IN ( 
                SELECT Underwriting___DIRECT_MSTR_PLCY_OID  AS BE_ID    FROM Reporting.Fact_Policy WITH (NOLOCK)    GROUP BY Underwriting___DIRECT_MSTR_PLCY_OID
                    UNION
                SELECT Claims___DIRECT_MSTR_PLCY_OID        AS BE_ID     FROM Reporting.Fact_Claim WITH (NOLOCK)     GROUP BY Claims___DIRECT_MSTR_PLCY_OID
            )

        ) D1 
    GROUP BY 
        BE_ID,
        Policy_Number,
        Policy_Section_Detail_Code,
        Master_Policy_Calculated,
        Master_Policy_Agreement_Type,                  
        Policy_Source,
        Branch,
        Branch_Group,
        Product_Code,
        Product,
        Renewal_Business_Description,
        Policy_is_Renewable,
        Assumed_Direct_Flag,
        PL_Primary_Excess_Flag,
        Lead_Follow,
        ADR_Level,
        Product_Department_Name,
        LOB_Code,
        LOB,
        Policy_Renewal_of,
        Policy_Status,
        Underwriting_Year,
        Inception_Date,
        Expiry_Date,
        Assured_Code,
        Assured_Legal_Name,
        Assured_Country,
        Reassured_Legal_Name,
        Section_Detail_Name,
        
        Risk_Location_Country,
        Reassured_Country,

        Assured_NAIC_Sector,
        Assured_NAIC_Subsector,
        Assured_NAIC_Industry,
        Assured_NAIC_Industry_Group,

        Broker_Code,
        Broker_Legal_Name,
        Broker_Group,
        Distribution_Channel__AAO_
            
    ORDER BY
        BE_ID,
        Policy_Number,
        Policy_Section_Detail_Code
    ;
        

    -------------------------------------------
    -- STEP 2b) Extract lists of UPDATES/INSERTS
    -------------------------------------------

        -- 1) *UPDATES* (DELETE, INSERT) Existing Policy_Attribute entries with mismatched pa_hash keys
        --     *ONLY* applicable to incremental refresh
        DROP TABLE IF EXISTS #UWO_Dim_Policy_UPDATES;
        CREATE TABLE #UWO_Dim_Policy_UPDATES (BE_ID VARCHAR(255) COLLATE Latin1_General_CI_AI);
        
        IF @refreshType = 'Incremental'
        BEGIN
            INSERT INTO #UWO_Dim_Policy_UPDATES
            SELECT pa.BE_ID
            FROM 
                Reporting.Dim_Policy    pa WITH (NOLOCK)
                
                    INNER JOIN
                #TMP_Policy_Attributes_ALL    tmp
                    ON pa.BE_ID = tmp.BE_ID
                    AND pa.pa_hash <> tmp.pa_hash
                
            -- OPTION (RECOMPILE);
            PRINT '  Updates: ' + FORMAT(@@ROWCOUNT, '#,0') + ' BE_IDs';
        END


        -----------


        -- 2a) *INSERTS*     new UW/Claims BE_ID entries not already present in Policy_Attributes *NEW entries, no delete*   -- 2s --
        DROP TABLE IF EXISTS #UWO_Dim_Policy_INSERTS;
        CREATE TABLE #UWO_Dim_Policy_INSERTS (BE_ID VARCHAR(255) COLLATE Latin1_General_CI_AI);
        
        IF @refreshType = 'Incremental'
        BEGIN
            INSERT INTO #UWO_Dim_Policy_INSERTS 
            SELECT tmp.BE_ID
            FROM #TMP_Policy_Attributes_ALL    tmp
            WHERE tmp.BE_ID Not In (SELECT pa.BE_ID FROM Reporting.Dim_Policy pa WITH (NOLOCK))
            
            -- OPTION (RECOMPILE) 
            PRINT '  Premium,Claims new entries: ' + FORMAT(@@ROWCOUNT, '#,0') + ' OIDs';
        END
    ---------------------------------------------------------------


    BEGIN TRY
        BEGIN TRANSACTION;    

            ---------------------------------------------------------------
            -- STEP 3) DELETE / TRUNCATE records to be replaced
            ---------------------------------------------------------------
            IF @refreshType = 'Incremental'   -- list of BE_IDs to be DELETED
                BEGIN
                    DELETE FROM Reporting.Dim_Policy
                    WHERE BE_ID IN ( SELECT BE_ID FROM #UWO_Dim_Policy_UPDATES )
                     PRINT 'Incremental delete: ' + FORMAT(@@ROWCOUNT, '#,0') + ' rows deleted';
                END
                    
            ELSE IF @refreshType = 'Full refresh'
                BEGIN
                    TRUNCATE TABLE Reporting.Dim_Policy;
                    PRINT 'Full refresh. Truncate. Load all BE_IDs for GWP, Claims, Earnings';
                END;
            ---------------------------------------------------------------


            ---------------------------------------------------------------
            -- STEP 4) Main Build
            ---------------------------------------------------------------

            INSERT INTO Reporting.Dim_Policy
            SELECT *
            FROM #TMP_Policy_Attributes_ALL      tmp
            WHERE 
                @refreshType = 'Full refresh' 
                OR tmp.BE_ID IN ( 
                    SELECT BE_ID FROM #UWO_Dim_Policy_UPDATES
                        UNION
                    SELECT BE_ID FROM #UWO_Dim_Policy_INSERTS
                )
            ORDER BY
                BE_ID,
                Policy_Number,
                Policy_Section_Detail_Code
            
            OPTION (RECOMPILE)
            ;

			PRINT @refreshType + ' load completed: ' +  FORMAT(@@ROWCOUNT, '#,0') + ' rows inserted';


			---------------------------------------------------------------
            -- STEP 4) Remove Orphaned Dim Policy Records that no longer have Fact_Claim and Fact_Policy reference
            ---------------------------------------------------------------
			IF @refreshType = 'Incremental'
			BEGIN
				DELETE FROM Reporting.Dim_Policy
				WHERE 
				BE_ID NOT IN
				( 
					SELECT Underwriting___DIRECT_MSTR_PLCY_OID  AS BE_ID    FROM Reporting.Fact_Policy WITH (NOLOCK)    GROUP BY Underwriting___DIRECT_MSTR_PLCY_OID
						UNION
					SELECT Claims___DIRECT_MSTR_PLCY_OID        AS BE_ID     FROM Reporting.Fact_Claim WITH (NOLOCK)      GROUP BY Claims___DIRECT_MSTR_PLCY_OID
				)
				PRINT '  Deleted: ' + FORMAT(@@ROWCOUNT, '#,0') + ' BE_IDs';
			END

            -- =============================================
            -- End of custom code
            -- =============================================

        COMMIT TRANSACTION; 
    END TRY

    BEGIN CATCH
        IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION;
            END;
        THROW;
    END CATCH;


    -- Final tidy up CCI
    IF @refreshType = 'Full refresh'
        ALTER INDEX IDX_Dim_Policy_CCI ON Reporting.Dim_Policy REBUILD;
    ELSE
        ALTER INDEX IDX_Dim_Policy_CCI ON Reporting.Dim_Policy REORGANIZE; --WITH (COMPRESS_ALL_ROW_GROUPS = ON) -- ...REBUILD

