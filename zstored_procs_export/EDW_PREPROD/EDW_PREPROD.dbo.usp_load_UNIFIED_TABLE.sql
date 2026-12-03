-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_UNIFIED_TABLE



CREATE PROCEDURE [dbo].[usp_load_UNIFIED_TABLE]
AS

/*****************************************************************************
**  Name:	dbo.usp_load_UNIFIED_TABLE_Vendor
**  Desc:	This proc loads Payee data for SUN Source Systems into
**			EDW_PREPROD.dbo.[dbo].[UNIFIED_TABLE_DETAIL_TEMP].

 -----------------   ---------------------------------------
**   Author              Description
**	-----------------   ---------------------------------------
**	Mayur Rathi			Initial Version.
						Queries to insert data into unified table and generate hashvalues
**  Mayur Rathi         CLR-67 Exclude empty Company Code from unified table for all source systems     
**  Parag Tambe			CLR-186 (10-Oct-2025) Policy Status exclude list updated as per business advice                                       
															
*****************************************************************************/

SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
SET NOCOUNT ON;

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
	@vs_object_name VARCHAR(50);

SET @vn_error = 0;
SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID);
SET @vn_rows_processed = 0;
SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

BEGIN TRY
	BEGIN TRANSACTION;

	PRINT 'Starting oF Truncation and temp table creation ' + CONVERT(VARCHAR, GETDATE(), 120);
---------------------------------------------------------------------------------------------------------
TRUNCATE TABLE dbo.OFAC_Unified_Temp;
TRUNCATE TABLE dbo.OFAC_Unified_Detail_Temp;


/* Creating temp table for claims table to get claimant data*/

If(OBJECT_ID('tempdb..#mce') Is Not Null)
Begin
    Drop Table #mce
End;

Select m.CLM_MSTR_REF,
m.claim_source,
m.CLMT_LGL_NAME,
m.CLMT_CODE,
m.CLMT_ADDR_LINE1,
m.CLMT_ADDR_LINE2,
m.CLMT_ADDR_LINE3,
m.CLMT_ADDR_LINE4,
m.CLMT_ADDR_LINE5,
m.CLMT_DOM_ST_NM,
m.CLMT_DOM_CTRY_NM,
m.CLMT_POST_CD,
m.BIRTH_DATE,
m.CLM_STAT_NAME,
m.CLM_HNDLR_NAME,
m.AUTH_BY_NAME,
m.BE_ID,
m.MSTR_PLCY_PARENT,
m.hndl_brnch_name,
m.DT_LOSS_FROM,
m.ATTCH_DT,
m.LOSS_AREA_NAME,
R1.CLAIM_PAYMENT_AUTH_OID,
R1.DIRECT_MSTR_PLCY_OID,r1.CLM_SECT_OID,r1.CLM_PD_ORIG,r1.PAYEE_OID into #mce from map_clm_edw (nolock) m 
left join EDW_PREPROD.whsusr.RS_DIRECT_CLAIM (nolock) R1
on M.BE_ID=R1.CLM_SECT_OID and r1.CLM_PD_ORIG >0
where ISNULL(clm_stat_name, 'Closed') NOT IN ('Finalised','Closed')
and CLMT_CODE NOT IN ('-9999', 'NOOID','Not classified at this level');



Create index mce_beid_idx on #mce (be_id);

Create index mce_claimsource_idx on #mce (claim_source);

/* Creating temp table for policy table to get assured and broker data*/

If(OBJECT_ID('tempdb..#mpd') Is Not Null)
Begin
    Drop Table #mpd
End;


SELECT distinct mpd.POLICY_SOURCE,
mpd.ASSRD_LEGAL_NM,
mpd.ASSRD_CD,
mpd.PLCY_STAT_NAME ,
mpd.INCEPT__1 ,
mpd.EXP__1 ,
mpd.UW_NAME ,
mpd.PLCY_NBR ,
mpd.BRANCH_NAME ,
mpd.PLCY_LOB_NAME ,
mpd.PLCY_PROD_DEPT_NAME ,
mpd.ASSRD_ADDR_1,
mpd.ASSRD_ADDR_2,
mpd.ASSRD_ADDR_3,
mpd.ASSRD_ADDR_4,
mpd.ASSRD_ADDR_5,
mpd.[ASSRD_ST],
mpd.[ASSRD_CTRY],
mpd.[ASSRD_POSTAL_CD],
mpd.assrd,
mpd.BRKR_NAME,
mpd.BRKR_CD,
mpd.brkr,
mpd.PROD_NAME,
mpd.END_DATE,
mpd.BE_ID
INTO #MPD
FROM EDW_PREPROD.DBO.MAP_POLICY_DIRECT (nolock) mpd
LEFT JOIN	[WHSUSR].[RS_DIRECT_CLAIM] (nolock) clm ON clm.[DIRECT_MSTR_PLCY_OID] = mpd.[BE_ID] AND mpd.MSTR_PLCY_CD_1 IN ('1','Not Classified at this level')
LEFT JOIN	[dbo].[MAP_CLM_EDW] (nolock) c ON clm.[CLM_SECT_OID] = c.[BE_ID] 
where mpd.[END_DATE] ='9999-12-31'
AND ( mpd.[ASSRD_CD] NOT IN ('-9999', 'NOOID') or  mpd.[BRKR_CD] NOT IN ('-9999', 'NOOID')) and policy_source in ('Genius','Websure','Openbox','Dragon','Premium')
and  ((mpd.[EXP__1] >= GETDATE() and  PLCY_STAT_NAME not in ('BOR-Lost',
'Cancelled',
'Dec-BOR',
'DecliinedA&E',
'Declined',
'Deleted',
'Expired',
'Held-BORCntrmand',
'Lost Renewal',
'NonRenewed',
'Refused',
'Void',
'Withdrawn',
'Declined Renewal',
'Policy Declined',
'Quote Not Taken Up',
'Renewal Quote Declined',
'Renewal Quote Version Declined',
'Submission Not Taken Up',
'Blocked',
'NTU',
'Deleted Renewal',
'Lapsed',
---below added to exclude list per business advise - CLR-186
'Historic Not Taken Up',
'Historic Pending',
'Not classified at this level',
'Grp guides etc',
'GTE Discharged',
'Locl guides etc',
'Prop. sold etc')) or ISNULL(c.[CLM_STAT_NAME], 'Closed') NOT IN ('Finalised','Closed') ) ;


CREATE INDEX mpd_assrd_idx
ON #mpd
            (
                          ASSRD

             );

CREATE INDEX mpd_assrd_cd_idx
ON #mpd
            (
                          ASSRD_cd

             );

CREATE INDEX mpd_brkr_cd_idx
ON #mpd
            (
                          brkr_cd

             );

CREATE INDEX mpd_brkr_idx
ON #mpd
            (
                          BRKR

             );

CREATE INDEX mpd_be_id_idx
ON #mpd
            (
                          BE_ID

             );

CREATE INDEX mpd_policy_source_idx
ON #mpd
            (
                          policy_source

             );
             

/*
If(OBJECT_ID('tempdb..#MPD1') Is Not Null)
Begin
    Drop Table #MPD1
End;


Select BE_ID,PLCY_NBR,Branch_Name,UW_NAME,INCEPT__1,EXP__1,PLCY_STAT_NAME,PLCY_LOB_NAME,PLCY_PROD_DEPT_NAME into #MPD1 from EDW_PREPROD.dbo.MAP_POLICY_DIRECT (nolock);

CREATE INDEX mpd_be_id_idx
ON #MPD1 
            (
                          BE_ID

             );
             
*/

/* we are creating the temporary table to get premium xmm600 for Australia,hongkong,Singapore,Labuan
and creating the indexes for performance tuning for assured,payee,claimant,broker*/

If(OBJECT_ID('tempdb..#All_Premium_xmm600_temp') Is Not Null)
Begin
    Drop Table #All_Premium_xmm600_temp
End;

SELECT acno, icno, 'Australia' as feed_name INTO #All_Premium_xmm600_temp
FROM AW_SRC.[premium_australia].[xmm600] (nolock)
UNION ALL
SELECT acno, icno, 'HongKong' as feed_name FROM AW_SRC.[premium_hongkong].[xmm600] (nolock)
UNION ALL
SELECT acno, icno, 'Labuan' as feed_name FROM AW_SRC.[premium_labuan].[xmm600] (nolock)
UNION ALL
SELECT acno, icno, 'Singapore' as feed_name FROM AW_SRC.[premium_singapore].[xmm600] (nolock);


CREATE INDEX All_Premium_xmm600_idx
ON #All_Premium_xmm600_temp
             (
                          acno,icno,feed_name
             );



/* we are creating the temporary table to get premium clm100 for Australia,hongkong,Singapore,Labuan
and creating the indexes for performance tuning*/

If(OBJECT_ID('tempdb..#All_Premium_clm100_temp') Is Not Null)
Begin
    Drop Table  #All_Premium_clm100_temp
End;

SELECT claim, insref, 'Australia' as feed_name INTO #All_Premium_clm100_temp
FROM AW_SRC.[premium_australia].[clm100] (nolock)
UNION ALL
SELECT claim, insref, 'HongKong' as feed_name FROM AW_SRC.[premium_hongkong].[clm100] (nolock)
UNION ALL
SELECT claim, insref, 'Labuan' as feed_name FROM AW_SRC.[premium_labuan].[clm100] (nolock)
UNION ALL
SELECT claim, insref, 'Singapore' as feed_name FROM AW_SRC.[premium_singapore].[clm100] (nolock);


CREATE INDEX All_Premium_clm100_idx
ON #All_Premium_clm100_temp
             (
                          claim,insref,feed_name
             );



/* As RS_DIRECT_UNDERWRITING is having huge without index
we are creating the temporary table 
along with index for performance tuning for payee openbox and genius */

If(OBJECT_ID('tempdb..#rs_direct_underwriting_temp') Is Not Null)
Begin
    Drop Table #rs_direct_underwriting_temp
End;

/*SELECT distinct PREMIUMUSD,DIRECT_MSTR_PLCY_OID
INTO #rs_direct_underwriting_temp
FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING
 where PREMIUMUSD <> 0;*/--We are replacing with new code  02/07/2025*/

SELECT sum(PREMIUMUSD) as PREMIUMUSD, DIRECT_MSTR_PLCY_OID
INTO #rs_direct_underwriting_temp
FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING (nolock)
WHERE PREMIUMUSD <> 0
group by DIRECT_MSTR_PLCY_OID;


CREATE INDEX rs_direct_underwriting_temp_idx
ON #rs_direct_underwriting_temp
            (
                          PREMIUMUSD,
                          DIRECT_MSTR_PLCY_OID

             );


-------------------------------------------------------------------------------------------

PRINT 'Assured started' + CONVERT(VARCHAR, GETDATE(), 120);


exec [dbo].[usp_load_OFAC_UNIFIED_ASSURED];

PRINT 'Assured done, Vendor started' + CONVERT(VARCHAR, GETDATE(), 120);

exec [dbo].[usp_load_OFAC_UNIFIED_Vendor];

PRINT 'Vendor done, Broker started' + CONVERT(VARCHAR, GETDATE(), 120);

exec [dbo].[usp_load_OFAC_UNIFIED_Broker];

PRINT 'Broker done, Payee started' + CONVERT(VARCHAR, GETDATE(), 120);

exec [dbo].[usp_load_OFAC_UNIFIED_Payee];

PRINT 'Payee done, Claimant started' + CONVERT(VARCHAR, GETDATE(), 120);

exec [dbo].[usp_load_OFAC_UNIFIED_Claimant];

PRINT 'Claimant done, insert to temp table started' + CONVERT(VARCHAR, GETDATE(), 120);

    
    ---------------------------------------Inserting Data into dbo.OFAC_Unified_Temp---------------------------------------------------

        Insert Into dbo.OFAC_Unified_Temp (
                    SourceSystem,
                    --Entity_Type,
                    EntityDescription,
                    Code ,
                    [Name],
                    Address1,
                    Address2,
                    Address3,
                    Address4,
                    Address5,
					[City],
                    [state],
                    country, 
                    Postalcode,
                    DOB,
                    PolicyStatus,
                    PolicyStartDate,
                    PolicyEndDate,
                    UnderwriterName, 
                    PolicyNumber ,
                    Icno,
                    Branch,
                    LOB,
                    Department,
                    ClaimStatus, 
                    PaymentAuthorizationDate, 
                    ClaimsHandler, 
                    ClaimpaymentAuthorizerName, 
                    ClaimReferenceNumber, 
                    PremiumAmount, 
                    TotalPaid, 
                    Yearofaccount, 
                    LocationofLossCountry, 
                    DateOfLossFrom,
					isactive,
					feedname,
                    hashvalue,
                    hashvalue2,
					hashvalue_pii
                )
            SELECT
                     SourceSystem,
                    --Entity_Type,
                    EntityDescription,
                    Code ,
                    [Name],
                    Address1,
                    Address2,
                    Address3,
                    Address4,
                    Address5,
					[City],
                    [state],
                    country, 
                    Postalcode,
                    DOB,
                    PolicyStatus,
                    PolicyStartDate,
                    PolicyEndDate,
                    UnderwriterName, 
                    PolicyNumber ,
                    Icno,
                    Branch,
                    LOB,
                    Department,
                    ClaimStatus, 
                    PaymentAuthorizationDate, 
                    ClaimsHandler, 
                    ClaimpaymentAuthorizerName, 
                    ClaimReferenceNumber, 
                    PremiumAmount, 
                    TotalPaid, 
                    Yearofaccount, 
                    LocationofLossCountry, 
                    DateOfLossFrom,
					isactive,
					feedname, 
					SUBSTRING(master.dbo.fn_varbintohexstr(HASHBYTES('SHA1', (
                                        CAST(ISNULL(upper([SourceSystem]), 0) AS VARCHAR(255)) +
                                        CAST(ISNULL(upper(EntityDescription), 0) AS VARCHAR(255)) +
                                        CAST(ISNULL(upper([Policynumber]), 0) AS VARCHAR(800)) +
                                        CAST(ISNULL(upper([Name]), 0) AS VARCHAR(800)) COLLATE Latin1_General_100_CI_AS_SC_UTF8 +
                                        CAST(ISNULL(upper([Code]), 0) AS VARCHAR(1000)) COLLATE Latin1_General_100_CI_AS_SC_UTF8 +
                                        CAST(ISNULL(upper([Address1]), 0) AS VARCHAR(4000)) COLLATE Latin1_General_100_CI_AS_SC_UTF8 +
                                        CAST(ISNULL(upper([Address2]), 0) AS VARCHAR(4000)) COLLATE Latin1_General_100_CI_AS_SC_UTF8 +
                                        CAST(ISNULL(upper([Address3]), 0) AS VARCHAR(4000)) COLLATE Latin1_General_100_CI_AS_SC_UTF8 +
                                        CAST(ISNULL(upper([Address4]), 0) AS VARCHAR(4000)) COLLATE Latin1_General_100_CI_AS_SC_UTF8 +
                                        CAST(ISNULL(upper([Address5]), 0) AS VARCHAR(4000)) COLLATE Latin1_General_100_CI_AS_SC_UTF8 +
										CAST(ISNULL(upper([City]), 0) AS VARCHAR(800)) COLLATE Latin1_General_100_CI_AS_SC_UTF8 +
                                        CAST(ISNULL(upper([State]), 0) AS VARCHAR(800)) COLLATE Latin1_General_100_CI_AS_SC_UTF8 +
                                        CAST(ISNULL(upper([Country]), 0) AS VARCHAR(800)) COLLATE Latin1_General_100_CI_AS_SC_UTF8 +
                                        CAST(ISNULL(upper([PostalCode]), 0) AS VARCHAR(800)) COLLATE Latin1_General_100_CI_AS_SC_UTF8 +
                                        CAST(ISNULL(upper([DOB]), 0) AS VARCHAR(20)) +
                                        CAST(ISNULL(upper([PolicyStatus]), 0) AS VARCHAR(255)) +
                                        CAST(ISNULL(upper([ClaimStatus]), 0) AS VARCHAR(800)) +
                                        CAST(ISNULL(upper([PolicyStartDate]), 0) AS VARCHAR(20)) +
                                        CAST(ISNULL(upper([PolicyEndDate]), 0) AS VARCHAR(20)) +
                                        CAST(ISNULL(upper([PaymentAuthorizationDate]), 0) AS VARCHAR(20)) +
                                        CAST(ISNULL(upper([UnderwriterName]), 0) AS VARCHAR(255)) +
                                        CAST(ISNULL(upper([ClaimsHandler]), 0) AS VARCHAR(255)) +
                                        CAST(ISNULL(upper([ClaimpaymentAuthorizerName]), 0) AS VARCHAR(255)) +
                                        CAST(ISNULL(upper([ClaimReferenceNumber]), 0) AS VARCHAR(800)) +
                                        CAST(ISNULL(upper([Icno]), 0) AS VARCHAR(255)) +
                                        CAST(ISNULL(upper([Branch]), 0) AS VARCHAR(255)) +
                                        CAST(ISNULL(upper([LOB]), 0) AS VARCHAR(255)) +
                                        CAST(ISNULL(upper([Department]), 0) AS VARCHAR(255)) +
                                        CAST(ISNULL(upper([PremiumAmount]), 0) AS VARCHAR(20)) +
                                        CAST(ISNULL(upper([TotalPaid]), 0) AS VARCHAR(20)) +
                                        CAST(ISNULL(upper([Yearofaccount]), 0) AS VARCHAR(20)) +
                                        CAST(ISNULL(upper([LocationofLossCountry]), 0) AS VARCHAR(800)) +
                                        CAST(ISNULL(upper([DateOfLossFrom]), 0) AS VARCHAR(20))+
                                        CAST(ISNULL(upper([feedname]), 0) AS VARCHAR(20))
                                            ))), 3, 32) COLLATE Latin1_General_CI_AI AS HashValue, -- Generating a common hashkey for all values
                SUBSTRING(master.dbo.fn_varbintohexstr(HASHBYTES('SHA1', (
                                        CAST(ISNULL(upper([Name]), 0) AS VARCHAR(800)) COLLATE Latin1_General_100_CI_AS_SC_UTF8 +
                                        CAST(ISNULL(upper([Code]), 0) AS VARCHAR(1000)) COLLATE Latin1_General_100_CI_AS_SC_UTF8 +
                                        --CAST(ISNULL(upper([Address1]), 0) AS VARCHAR(4000)) COLLATE Latin1_General_100_CI_AS_SC_UTF8 +
                                        --CAST(ISNULL(upper([Address2]), 0) AS VARCHAR(4000)) COLLATE Latin1_General_100_CI_AS_SC_UTF8 +
                                        --CAST(ISNULL(upper([Address3]), 0) AS VARCHAR(4000)) COLLATE Latin1_General_100_CI_AS_SC_UTF8 +
                                        --CAST(ISNULL(upper([Address4]), 0) AS VARCHAR(4000)) COLLATE Latin1_General_100_CI_AS_SC_UTF8 +
                                        --CAST(ISNULL(upper([Address5]), 0) AS VARCHAR(4000)) COLLATE Latin1_General_100_CI_AS_SC_UTF8 +
										--CAST(ISNULL(upper([City]), 0) AS VARCHAR(800)) COLLATE Latin1_General_100_CI_AS_SC_UTF8 +
                                        --CAST(ISNULL(upper([State]), 0) AS VARCHAR(800)) COLLATE Latin1_General_100_CI_AS_SC_UTF8 +
                                        CAST(ISNULL(upper([Country]), 0) AS VARCHAR(800)) COLLATE Latin1_General_100_CI_AS_SC_UTF8 +
                                        --CAST(ISNULL(upper([PostalCode]), 0) AS VARCHAR(800)) COLLATE Latin1_General_100_CI_AS_SC_UTF8+
                                        CAST(ISNULL(upper([feedname]), 0) AS VARCHAR(20)) +
                                        CAST(ISNULL(upper([SourceSystem]), 0) AS VARCHAR(800)) COLLATE Latin1_General_100_CI_AS_SC_UTF8
                                            ))), 3, 32) COLLATE Latin1_General_CI_AI AS hashvalue2, --hashvalue with feedname 
                SUBSTRING(master.dbo.fn_varbintohexstr(HASHBYTES('SHA1', (
                                        CAST(ISNULL(upper([Name]), 0) AS VARCHAR(800)) COLLATE Latin1_General_100_CI_AS_SC_UTF8 +
                                        CAST(ISNULL(upper([Code]), 0) AS VARCHAR(1000)) COLLATE Latin1_General_100_CI_AS_SC_UTF8 +
                                        --CAST(ISNULL(upper([Address1]), 0) AS VARCHAR(4000)) COLLATE Latin1_General_100_CI_AS_SC_UTF8 +
                                        --CAST(ISNULL(upper([Address2]), 0) AS VARCHAR(4000)) COLLATE Latin1_General_100_CI_AS_SC_UTF8 +
                                        --CAST(ISNULL(upper([Address3]), 0) AS VARCHAR(4000)) COLLATE Latin1_General_100_CI_AS_SC_UTF8 +
                                        --CAST(ISNULL(upper([Address4]), 0) AS VARCHAR(4000)) COLLATE Latin1_General_100_CI_AS_SC_UTF8 +
                                        --CAST(ISNULL(upper([Address5]), 0) AS VARCHAR(4000)) COLLATE Latin1_General_100_CI_AS_SC_UTF8 +
										--CAST(ISNULL(upper([City]), 0) AS VARCHAR(800)) COLLATE Latin1_General_100_CI_AS_SC_UTF8 +
                                        --CAST(ISNULL(upper([State]), 0) AS VARCHAR(800)) COLLATE Latin1_General_100_CI_AS_SC_UTF8 +
                                        CAST(ISNULL(upper([Country]), 0) AS VARCHAR(800)) COLLATE Latin1_General_100_CI_AS_SC_UTF8 +
                                        --CAST(ISNULL(upper([PostalCode]), 0) AS VARCHAR(800)) COLLATE Latin1_General_100_CI_AS_SC_UTF8 +
                                        CAST(ISNULL(upper([SourceSystem]), 0) AS VARCHAR(800)) COLLATE Latin1_General_100_CI_AS_SC_UTF8
                                            ))), 3, 32) COLLATE Latin1_General_CI_AI AS hashvalue_pii -- hashvalue without feedname to be sent to Complaince Link
	    FROM(
        Select  SourceSystem,
                    --Entity_Type,
                    EntityDescription,
					ISNULL(NULLIF(Code,'Uncoded'),'') as Code,
                    Max(REPLACE(ISNULL(NULLIF([Name],'Uncoded'),''),',','')) as [Name],
                    Max(REPLACE(ISNULL(NULLIF(Address1,'Uncoded'),''),',','')) as Address1,
                    Max(REPLACE(ISNULL(NULLIF(Address2,'Uncoded'),''),',','')) as Address2,
                    Max(REPLACE(ISNULL(NULLIF(Address3,'Uncoded'),''),',','')) as Address3,
                    Max(REPLACE(ISNULL(NULLIF(Address4,'Uncoded'),''),',','')) as Address4,
                    Max(REPLACE(ISNULL(NULLIF(Address5,'Uncoded'),''),',','')) as Address5,
					Max(REPLACE(ISNULL(NULLIF([City],'Uncoded'),''),',','')) as [City],
                    Max(REPLACE(ISNULL(NULLIF([state],'Uncoded'),''),',','')) as [state],
                    Max(REPLACE(ISNULL(NULLIF(country,'Uncoded'),''),',','')) as country, 
                    Max(REPLACE(ISNULL(NULLIF(Postalcode,'Uncoded'),''),',','')) as Postalcode,
                    MAX(DOB) as DOB,
                    MAX(ISNULL(NULLIF(PolicyStatus,'Uncoded'),'')) as PolicyStatus,
                    MAX(PolicyStartDate) as PolicyStartDate,
                    MAX(PolicyEndDate) as PolicyEndDate,
                    ISNULL(NULLIF(UnderwriterName,'Uncoded'),'') as UnderwriterName, 
                    ISNULL(NULLIF(PolicyNumber,'Uncoded'),'') PolicyNumber ,
                    MAX(ISNULL(NULLIF(Icno,'Uncoded'),'')) as Icno ,
                    MAX(ISNULL(NULLIF(Branch,'Uncoded'),'')) as Branch,
                    ISNULL(NULLIF(LOB,'Uncoded'),'') as LOB,
                    ISNULL(NULLIF(Department,'Uncoded'),'') as Department,
                    MAX(ISNULL(NULLIF(ClaimStatus,'Uncoded'),'')) as ClaimStatus, 
                    MAX(PaymentAuthorizationDate) as PaymentAuthorizationDate, 
                    ISNULL(NULLIF(ClaimsHandler,'Uncoded'),'') as ClaimsHandler, 
                    MAX(ISNULL(NULLIF(ClaimpaymentAuthorizerName,'Uncoded'),'')) as ClaimpaymentAuthorizerName, 
                    ISNULL(NULLIF(ClaimReferenceNumber,'Uncoded'),'') as ClaimReferenceNumber, 
                    Sum(PremiumAmount) as PremiumAmount, 
                    Sum(TotalPaid) as TotalPaid, 
                    Max(Yearofaccount) as Yearofaccount, 
                    Max(LocationofLossCountry) as LocationofLossCountry, 
                    Max(DateOfLossFrom) as DateOfLossFrom,
					1 as isactive,
					CASE
                        WHEN (Branch) IN ('AWAC Singapore','AWAC Singapore Astra','SINGPO','AWAC Singapore Lloyds','AWAC Singapore Lloyds Delta') THEN 'Singapore_feed'
                        WHEN (Branch) in ('AWAC Brussels Lloyds') THEN 'Lloyds_feed'
                        ELSE 'Global_feed' 
                    END AS feedname
					FROM dbo.OFAC_Unified_Detail_Temp t1
                    GROUP BY t1.EntityDescription,
                        t1.SourceSystem,
                        ISNULL(NULLIF(PolicyNumber,'Uncoded'),''),
                        ISNULL(NULLIF(Code,'Uncoded'),''),
						ISNULL(NULLIF(ClaimReferenceNumber,'Uncoded'),''),
						ISNULL(NULLIF(ClaimsHandler,'Uncoded'),''),
						ISNULL(NULLIF(Department,'Uncoded'),''),
						ISNULL(NULLIF(LOB,'Uncoded'),''),
						ISNULL(NULLIF(UnderwriterName,'Uncoded'),''),
						CASE
                        WHEN (Branch) IN ('AWAC Singapore','AWAC Singapore Astra','SINGPO','AWAC Singapore Lloyds','AWAC Singapore Lloyds Delta') THEN 'Singapore_feed'
                        WHEN (Branch) in ('AWAC Brussels Lloyds') THEN 'Lloyds_feed'
                        ELSE 'Global_feed' 
                    END) x;



PRINT 'Temp table insert done, unified table insert started'+ CONVERT(VARCHAR, GETDATE(), 120);


-------------------------------------------------Inserting Data into OFAC_UNIFIED----------------------------------------------------

 
        Insert Into dbo.OFAC_UNIFIED (
                    SourceSystem,
                    --Entity_Type,
                    EntityDescription,
                    [Name],
                    Code ,
                    Address1,
                    Address2,
                    Address3,
                    Address4,
                    Address5,
					City,
                    [State] ,
                    Country, 
                    PostalCode,
                    DOB,
                    PolicyStatus,
                    PolicyStartDate,
                    PolicyEndDate,
                    UnderwriterName, 
                    PolicyNumber ,
                    Icno,
                    Branch,
                    LOB,
                    Department,
                    [ClaimStatus],
                    [PaymentAuthorizationDate],
                    [ClaimsHandler],
                    [ClaimPaymentAuthorizerName],
                    [ClaimReferenceNumber],
                    [PremiumAmount],
                    [TotalPaid],
                    [YearOfAccount],
                    [LocationOfLossCountry],
                    [DateOfLossFrom],
                    isactive,
                    hashvalue,
					feedname,
                    hashvalue2,
                    hashvalue_pii
                )
            SELECT
                SourceSystem,
                --EntityType,
                EntityDescription,
                [Name],
                Code ,
                Address1,
                Address2,
                Address3,
                Address4,
                Address5,
				City,
                [State] ,
                Country, 
                PostalCode,
                DOB,
                PolicyStatus,
                PolicyStartDate,
                PolicyEndDate,
                UnderwriterName, 
                PolicyNumber ,
                Icno,
                Branch,
                LOB,
                Department,
                [ClaimStatus],
				[PaymentAuthorizationDate],
				[ClaimsHandler],
				[ClaimPaymentAuthorizerName],
				[ClaimReferenceNumber],
				[PremiumAmount],
				[TotalPaid],
				[YearOfAccount],
				[LocationOfLossCountry],
				[DateOfLossFrom],
                isactive,
                hashvalue,
				feedname,
                hashvalue2,
                hashvalue_pii
            FROM (
                MERGE EDW_PREPROD.dbo.OFAC_UNIFIED t
                USING dbo.OFAC_Unified_Temp s
                    ON t.EntityDescription = s.EntityDescription
                        AND t.SourceSystem = s.SourceSystem
                        and t.policynumber = s.policynumber
                        and t.code = s.code
						and t.ClaimReferenceNumber=s.ClaimReferenceNumber
						and t.ClaimsHandler=s.ClaimsHandler
						and t.department=s.department
						and t.lob= s.lob
						and t.UnderwriterName=s.UnderwriterName
						and t.feedname=s.feedname
                WHEN NOT MATCHED 
                        AND (s.Code IS NOT NULL and s.code <> '') --CLR-67
                    THEN
                        INSERT (
                            SourceSystem,
                            --Entity_Type,
                            EntityDescription,
                            [Name],
                            Code ,
                            Address1,
                            Address2,
                            Address3,
                            Address4,
                            Address5,
							City,
                            [State] ,
                            Country, 
                            PostalCode,
                            DOB,
                            PolicyStatus,
                            PolicyStartDate,
                            PolicyEndDate,
                            UnderwriterName, 
                            PolicyNumber ,
                            Icno,
                            Branch,
                            LOB,
                            Department,
                            [ClaimStatus],
                            [PaymentAuthorizationDate],
                            [ClaimsHandler],
                            [ClaimPaymentAuthorizerName],
                            [ClaimReferenceNumber],
                            [PremiumAmount],
                            [TotalPaid],
                            [YearOfAccount],
                            [LocationOfLossCountry],
                            [DateOfLossFrom],
                            isactive,
                            hashvalue,
							feedname,
                            hashvalue2,
                            hashvalue_pii
                            )
                        VALUES (
                            s.SourceSystem,
                            --s.Entity_Type,
                            s.EntityDescription,
                            s.[Name],
                            s.Code ,
                            s.Address1,
                            s.Address2,
                            s.Address3,
                            s.Address4,
                            s.Address5,
							s.City,
                            s.[State] ,
                            s.Country, 
                            s.PostalCode,
                            s.DOB,
                            s.PolicyStatus,
                            s.PolicyStartDate,
                            s.PolicyEndDate,
                            s.UnderwriterName, 
                            s.PolicyNumber ,
                            s.Icno,
                            s.Branch,
                            s.LOB,
                            s.Department,
                            s.[ClaimStatus],
				            s.[PaymentAuthorizationDate],
				            s.[ClaimsHandler],
				            s.[ClaimPaymentAuthorizerName],
				            s.[ClaimReferenceNumber],
				            s.[PremiumAmount],
				            s.[TotalPaid],
				            s.[YearOfAccount],
				            s.[LocationOfLossCountry],
				            s.[DateOfLossFrom],
                            s.isactive,
                            s.hashvalue,
							s.feedname,
                            s.hashvalue2,
                            s.hashvalue_pii)
                WHEN MATCHED
                    AND (t.hashvalue <> s.hashvalue OR t.IsActive = 0) --changed or reactivated
                    AND t.IsCurrent = 1
                    THEN
                        
						UPDATE
                        SET t.[UpdatedTimestamp] = GETDATE(), 
						t.pii_change = CASE				--Checking if a records has a name,code or address changed
                             WHEN t.hashvalue2 <> s.hashvalue2 THEN 'Y'
                             WHEN t.hashvalue2 = s.hashvalue2 THEN 'N'
                           END,
                            t.IsCurrent = 0

                WHEN NOT MATCHED BY SOURCE -- Deactivating records which are no longer coming from source
                    AND t.IsCurrent = 1
                    AND t.IsActive = 1
                    THEN
                        UPDATE
                        SET t.[UpdatedTimestamp] = GETDATE(),
                            t.IsActive = 0
                    OUTPUT $ACTION Action_Out,
				s.SourceSystem,
                --s.Entity_Type,
                s.EntityDescription,
                s.[Name],
                s.Code ,
                s.Address1,
                s.Address2,
                s.Address3,
                s.Address4,
                s.Address5,
				s.City,
                s.[State] ,
                s.Country, 
                s.PostalCode,
                s.DOB,
                s.PolicyStatus,
                s.PolicyStartDate,
                s.PolicyEndDate,
                s.UnderwriterName, 
                s.PolicyNumber ,
                s.Icno,
                s.Branch,
                s.LOB,
                s.Department,
                s.[ClaimStatus],
				s.[PaymentAuthorizationDate],
				s.[ClaimsHandler],
				s.[ClaimPaymentAuthorizerName],
				s.[ClaimReferenceNumber],
				s.[PremiumAmount],
				s.[TotalPaid],
				s.[YearOfAccount],
				s.[LocationOfLossCountry],
				s.[DateOfLossFrom],
                s.isactive,
                s.hashvalue,
				s.feedname,
				s.hashvalue2,
                s.hashvalue_pii
		) AS MERGE_OUT
	WHERE MERGE_OUT.Action_Out = 'UPDATE'
		AND NOT MERGE_OUT.[IsActive] IS NULL;
			 ;
			 PRINT 'unified table insert done, vendor update started'+ CONVERT(VARCHAR, GETDATE(), 120);
--------------------------------------------------------
--SUN records can not be deactivated

  UPDATE dbo.OFAC_UNIFIED
    SET [Isactive] = 1
    WHERE [SourceSystem] = 'SUN';
	 PRINT ' vendor update Done'+ CONVERT(VARCHAR, GETDATE(), 120);
-----------------------------------------------------------------
             
	SET @vn_rows_processed = ROWCOUNT_BIG();
	SET @vn_last_processed_event_id = SCOPE_IDENTITY();
	SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

	SELECT @vn_max_event_id = ISNULL(@vn_last_processed_event_id, @vn_max_event_id);

	SELECT @vdt_data_datetime = (
			SELECT sql_date
			FROM ETL.dbo.day
			WHERE today = 1
			);

	/*Update etl_controller:*/
	EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
		@pn_rows_processed = @vn_rows_processed,
		@pdt_data_datetime = @vdt_data_datetime,
		@pdt_process_start_datetime = @vdt_process_start_datetime,
		@pdt_process_end_datetime = @vdt_process_end_datetime,
		@pn_error_number = @vn_error,
		@ps_comment = NULL,
		@pn_max_processed_event_id = @vn_max_event_id;

COMMIT TRANSACTION;
END TRY

BEGIN CATCH
	IF @@TRANCOUNT > 0
	BEGIN
		ROLLBACK TRANSACTION;
	END;

	SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
	SET @vs_user_message = 'Error: Loading destination_table_name between ' + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and ' + CAST(@vn_max_event_id AS VARCHAR) + '.';

	/*Update etl_controller:*/
	EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
		@pn_rows_processed = @vn_rows_processed,
		@pdt_process_start_datetime = @vdt_process_start_datetime,
		@pdt_data_datetime = @vdt_data_datetime,
		@pdt_process_end_datetime = @vdt_process_end_datetime,
		@pn_error_number = @vn_error,
		@ps_comment = @vs_user_message,
		@pn_max_processed_event_id = @vn_max_event_id;

	/*Log error in error_log table */
	EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
		@object_name = @vs_object_name,
		@user_message = @vs_user_message,
		@status = 0,
		@remedy = 'Contact EDW team';

	/*Raise error to SQL Agent*/
	SET @vs_user_message = ERROR_MESSAGE();
	SET @vn_error_severity = ERROR_SEVERITY();
	SET @vn_error_state = ERROR_STATE();

	RAISERROR (
			@vs_user_message,
			@vn_error_severity,
			@vn_error_state
			);
END CATCH;

