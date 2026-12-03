
/********************************************/
/*       V16. Transactions                   */
/********************************************/
/*

Description:

Transaction view to bring out text

*/

CREATE VIEW dbo.V_API_TRANSACTIONS_ALL AS
SELECT
	tr.TRANSACTION_REF,
	tr.TRANSACTION_NOTE,
	tr.TRANSACTION_DATE,
	tr.BATCH_ID,
	tr.ad_id,
	c1.default_name col1,
	c2.default_name col2,
	c3.default_name col3,
	c4.default_name col4,
	c5.default_name col5
FROM  transactiont tr
	 LEFT OUTER JOIN wos_all c1
	 ON tr.inv1=c1.oid
	 LEFT OUTER JOIN wos_all c2
	 ON tr.inv2=c2.oid
	 LEFT OUTER JOIN wos_all c3
	 ON tr.inv3=c3.oid
	 LEFT OUTER JOIN wos_all c4
	 ON tr.inv4=c4.oid
	 LEFT OUTER JOIN wos_all c5
	 ON   tr.inv5=c5.oid

