
CREATE VIEW premium_singapore.VW_WICA_SLA1
AS
SELECT
i.dwldat AS [Technical Start Date],
7-DATEDIFF(dd,ISNULL(i.dwldat,i.entdat),GETDATE()) AS [Days remaining],
'' AS [SLA Completion Date],
7 AS [MOM SLA Target],
ISNULL(i.mompol,c.policy) AS [Policy no.],
i.ername AS [Insured's name],
i.clname AS [Claimant's Name],
i.dwldat AS [Date iReport Routed],
i.momclm AS [IR Ref No.],
i.irref AS [MOM Claim Ref No.],
c.claim AS [Our Claim no.],
TRY_CONVERT(VARCHAR, TRY_CONVERT(DATE,doa,103), 120) AS [Date of Loss (As per iReport)],
c.losdat AS [Date of Loss (As per Premium System)],
ISNULL(h.premium_user_name,'Uncoded') AS [Claim Handler],
ps.clstat AS [Claims Status],
t.itmdes AS [WICA Status],
t.asttyp AS [Assessment Type ],
t.corrpol AS [Correct Policy?],
t.rsnincorr AS [Incorrect reason]
 FROM AW_SRC.premium_singapore.ihm041 AS i
		LEFT JOIN AW_SRC.premium_singapore.ihm044 AS i4 ON i4.irref = i.irref AND i4.momclm = i.momclm
		LEFT JOIN AW_SRC.premium_singapore.clm100 AS c ON c.claim = i4.claim
		LEFT JOIN AW_SRC.premium_singapore.claim_status AS ps ON ps.claim = C.claim
        LEFT JOIN DM_DataStandard.premium.LoginUserMap h  ON c.nxtid = h.premium_user_id
		LEFT JOIN (SELECT i2.*,ROW_NUMBER() OVER(PARTITION BY claim,momclm ORDER BY recseq desc) AS rn,s.itmdes
		            FROM AW_SRC.premium_singapore.ihm042 i2
					LEFT JOIN AW_SRC.premium_singapore.sym100 AS s ON s.tabcod = 'U516' AND s.itmcod = i2.stat
					WHERE i2.dwldat IS NOT NULL
					 ) AS t ON t.momclm = i.irref AND rn=1

WHERE i.claim = ''--Unbound WICA iReport +
AND NOT EXISTS (SELECT 1 FROM AW_SRC.premium_singapore.ihm048 AS i8 WHERE i8.Key1= i.irref
                AND [action] IN ( 'MOM Notification Date','MoM Response Date')---the iReport should drop off when Claims Handler update the "MOM Response Date".
				 )-- iReports with no Change History
AND NOT EXISTS (SELECT 1  FROM AW_SRC.premium_singapore.wica_deletedIreports d WHERE d.momclm = i.irref )
--AND ps.clstat IN ('O','R');

