# Data Model

## Core Tables

| Table | Grain | Primary / Relationship Fields | Main Analytical Use |
|---|---|---|---|
| Customers | Customer record tied to an order | `customer_id`, `customer_unique_id` | Customer geography, repeat purchasing |
| Orders | One order | `order_id`, `customer_id` | Order status, purchase lifecycle, delivery |
| Order Items | One item line within an order | `order_id`, `order_item_id`, `product_id`, `seller_id` | Revenue, products, sellers, freight |
| Payments | Payment record for an order | `order_id`, `payment_sequential` | Payment type, installments, payment value |
| Reviews | Review record tied to an order | `review_id`, `order_id` | Review score and customer experience |
| Products | One product | `product_id`, `product_category_name` | Product category and physical attributes |
| Sellers | One seller | `seller_id` | Seller geography and performance |
| Geolocation | Coordinate observation by ZIP prefix | ZIP prefix | Customer/seller geographic analysis |
| Category Translation | Category mapping | `product_category_name` | English category labels |

## Relationship Notes

### Customers → Orders
`orders.customer_id = customers.customer_id`

For repeat-customer analysis, use `customer_unique_id` after joining customers to orders.

### Orders → Order Items
`orders.order_id = order_items.order_id`

This is a one-to-many relationship. Revenue should be calculated at item grain before combining with payment or review tables.

### Orders → Payments
`orders.order_id = payments.order_id`

An order may contain multiple payment rows. Payment values must be aggregated to order level before joining to order-level metrics.

### Orders → Reviews
`orders.order_id = reviews.order_id`

Review cardinality will be profiled before creating review-level or order-level metrics.

### Products → Order Items
`products.product_id = order_items.product_id`

### Sellers → Order Items
`sellers.seller_id = order_items.seller_id`

One order may contain items from multiple sellers, so seller metrics should remain at seller-item grain unless explicitly aggregated.

### Geolocation
The raw geolocation table may contain multiple coordinate observations for a ZIP prefix. It will be reduced to one representative coordinate per ZIP prefix before geographic joins.

## Join-Risk Principle

The project will avoid directly joining multiple one-to-many tables such as:

`orders → order_items → payments → reviews`

without first aggregating each table to the intended analytical grain.

This prevents inflated revenue, freight, payment, order, and review metrics.
