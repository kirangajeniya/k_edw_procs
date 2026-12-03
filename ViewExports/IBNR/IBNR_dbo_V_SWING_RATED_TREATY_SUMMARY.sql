
CREATE VIEW [dbo].[V_SWING_RATED_TREATY_SUMMARY]
AS
SELECT 
	'Uncoded' as CededPolicyNumber,
	'Uncoded' as TREATYNAME,
	TREATYLAYER,
	SubjectPremium,
	MINRATE,
	PROVISIONALRATE,
	MAXRATE,
	CEDEDRATE,
	LCF,
	COMMUTEFLAG,
	CONVERT(VARCHAR(10),COMMUTEDATE, 101) AS COMMUTEDATE,
	MinimumPremium,
	ProvisionalPremium,
	MaximumPremium,
	CurrentCededPremium,
	DiffToMinPrem,
	DiffToMaxPrem,
	FinTreaty
FROM 
	IBNR.dbo.V_ALLOC_CEP_SUMMARY V_ALLOC_CEP_SUMMARY
WHERE 
	SWINGRATED = 'Yes'

