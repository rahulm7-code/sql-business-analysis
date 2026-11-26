# KPI Definitions

Metric definitions are established before analysis so the project does not change KPI logic after seeing results.

## 1. Delivered Merchandise Revenue
`SUM(order_items.price)` for `order_status = 'delivered'`.

## 2. Freight Value
`SUM(order_items.freight_value)`.

## 3. Average Order Value
Delivered Merchandise Revenue / Distinct Delivered Orders.

## 4. Average Items per Delivered Order
Delivered Order-Item Rows / Distinct Delivered Orders.

## 5. Repeat Customer Rate
Customers with 2+ orders / Customers with at least 1 order, using `customer_unique_id`.

## 6. 90-Day Repeat Purchase Rate
Eligible customers with a second purchase within 90 days / Eligible customers with a first purchase and full 90-day observation window.

## 7. Average Days to Second Purchase
Second Purchase Date - First Purchase Date.

## 8. On-Time Delivery Rate
Orders delivered on/before estimated delivery date / Delivered orders with valid delivery timestamps.

## 9. Average Order-to-Delivery Time
`order_delivered_customer_date - order_purchase_timestamp`.

## 10. Freight-to-Price Ratio
Freight Value / Merchandise Price.

## 11. Average Review Score
`AVG(review_score)` for valid review rows.

## 12. Low Review Rate
Reviews with score 1 or 2 / All valid reviews.

## Supporting Metrics

- total orders
- delivered orders
- cancellation rate
- unique customers
- unique sellers
- seller revenue
- category revenue
- payment-method share
- average payment installments
- late-delivery days
- seller shipping-limit breach rate
- review coverage

## Metrics Explicitly Excluded

The following are not reported because the source does not directly support them:

- gross margin
- return rate
- refund rate
- payment failure rate
- payment recovery rate
- support contact rate
- support resolution time
- promotion effectiveness
