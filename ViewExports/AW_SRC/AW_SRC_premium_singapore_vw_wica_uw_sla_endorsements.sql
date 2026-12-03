
CREATE VIEW premium_singapore.vw_wica_uw_sla_endorsements
AS

--IF Inception date = tomorrow
--AW to send this = today
WITH latest_momtrans AS
(
	    SELECT *,
               ROW_NUMBER() OVER (PARTITION BY i5.key1, i5.key2, i5.key3 ORDER BY i5.entdat DESC,i5.enttim DESC) AS rn
        FROM AW_SRC.premium_singapore.ihm045 AS i5
        WHERE i5.msgtyp = 'WPS'
)
SELECT u.policy,
       u.rencnt,
       u.endcnt,
       u.dir_ri,
       u.poltyp AS ProductCode,
       x.poldes AS Product,
       u.comdat AS InceptionDate,
       u.trndat AS TransactionDate,
       u.expdat AS ExpiryDate,
       u.undyr AS UnderwritingYear,
	   CASE WHEN LTRIM(RTRIM(REPLACE(u.uwriter,'\',''))) = ' ' THEN 'Uncoded'
	        WHEN LTRIM(RTRIM(u.uwriter)) = 'N/A' THEN 'Uncoded'
			ELSE ISNULL(u.uwriter,'Uncoded')END AS Underwriter,
       u.agent AS BrokerCode,
       u.name1 AS AssuredName,
       IIF(u.rencnt = 0, 'New', 'Renewal') AS new_renewal_business,
       IIF(u.releas = 0, 'Pending', aps.be_name) AS PolicyStatus,
       IIF(u.releas = 1, 'Yes', 'No') AS Released_YesNo,
       i.entdat AS WICAtracker_EntryDate,
       i.msgsta AS WICAtracker_Status,
       i.msgdata AS WICAtracker_info,
       i.inout AS WICAtracker_inout,
      IIF(i.msgsta = 'C', 'Sent to MOM', 'Not sent to MOM') AS SLA_CompletionStatus,
      CASE WHEN (i.msgsta = 'C' AND u.comdat >= i.entdat) THEN  'On or before deadline'
	        WHEN (i.msgsta = 'C' AND u.comdat < i.entdat) THEN  'After deadline'
	        WHEN ISNULL(i.msgsta,'X') != 'C' AND DATEADD(DAY,-1,u.comdat) <= GETDATE() THEN 'Over due'
			WHEN ISNULL(i.msgsta,'X') != 'C' AND DATEADD(DAY,-1,u.comdat) > GETDATE()  THEN 'Not over due'
			ELSE 'Not over due'
			END
			 AS SLA_Outcome,
       u.issdat,
       u.reldat,
       u.entdat,
	   u.enddat
FROM AW_SRC.premium_singapore.uwm100 u
    LEFT JOIN AW_SRC.premium_singapore.xmm031 AS x
        ON x.poltyp = u.poltyp
    LEFT JOIN latest_momtrans AS i
            ON i.key1 = u.policy
           AND i.key2 = u.rencnt
           AND i.key3 = u.endcnt
           AND rn = 1
    LEFT JOIN DM_DataStandard.premium.PolicyStatusMap AS ps
        ON ps.PremiumPolicyStatusCode = u.polsta
    LEFT JOIN EDW_PREPROD.cognos.att_plcy_stat AS aps
        ON aps.plcy_stat_cd = ps.PolicyStatusCode
           AND aps.end_date = '9999-12-31'
WHERE u.comdat >= '2021-01-01'
AND u.endcnt > 0
AND ISNULL(u.deleted_flag, 0) = 0
AND EXISTS
(
    SELECT 1
    FROM AW_SRC.premium_singapore.uwm120 u2
    WHERE u2.policy = u.policy
          AND u2.rencnt = u.rencnt
          AND u2.class = 'WWC'
          AND u2.prem_r != 0.00
          AND ISNULL(u2.deleted_flag, 0) = 0
)
AND ISNULL(i.msgsta, '-9999') != 'C';

